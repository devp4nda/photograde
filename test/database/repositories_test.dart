import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:photograde/core/database/app_database.dart';
import 'package:photograde/core/database/repositories.dart';
import 'package:photograde/core/models/entities.dart';
import 'package:photograde/core/models/enums.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_database.dart';

void main() {
  sqfliteFfiInit();

  test('Class, Student, Exam (v2 fields), AnswerKey, and Submission CRUD', () async {
    final appDb = await openInMemoryTestDatabase();
    addTearDown(appDb.close);

    final classRepo = ClassRepository(appDb);
    final examRepo = ExamRepository(appDb);
    final subRepo = SubmissionRepository(appDb);

    final cls = await classRepo.upsertClass(
      name: 'Grade 10 - Newton',
      subject: 'Science',
      schoolYear: '2026-2027',
    );

    final inserted = await classRepo.importStudentsBulk(
      classId: cls.id,
      entries: const [
        (studentCode: '001', fullName: 'Alice Santos'),
        (studentCode: '002', fullName: 'Bob Reyes'),
        (studentCode: '001', fullName: 'Duplicate Code'),
      ],
    );
    expect(inserted, 2);

    final students = await classRepo.listStudents(cls.id);
    expect(students.length, 2);

    final exam = await examRepo.upsertExam(
      classId: cls.id,
      title: 'Quiz 1',
      totalItems: 2,
      sheetMode: SheetMode.borderedColumns,
      omrTemplateType: OmrTemplateType.items50,
      passingPercent: 75,
      defaultPoints: 1,
      examDate: DateTime(2026, 11, 25),
      choiceCount: 5,
      maxAllowedErasures: 2,
      sheetColumns: 3,
      rowsPerColumn: 20,
    );

    final reloadedExam = await examRepo.getExam(exam.id);
    expect(reloadedExam?.choiceCount, 5);
    expect(reloadedExam?.maxAllowedErasures, 2);
    expect(reloadedExam?.sheetColumns, 3);
    expect(reloadedExam?.rowsPerColumn, 20);

    await examRepo.replaceAnswerKey(
      examId: exam.id,
      items: [
        AnswerKeyItem(
          id: 'k1',
          examId: exam.id,
          questionNumber: 1,
          correctChoice: AnswerChoice.a,
        ),
        AnswerKeyItem(
          id: 'k2',
          examId: exam.id,
          questionNumber: 2,
          correctChoice: AnswerChoice.e,
        ),
      ],
    );

    final now = DateTime.now();
    await subRepo.saveSubmission(
      submission: Submission(
        id: 'sub1',
        examId: exam.id,
        studentId: students.first.id,
        studentNameSnapshot: students.first.fullName,
        scanMode: SheetMode.borderedColumns,
        earnedPoints: 2,
        maxPoints: 2,
        percentage: 100,
        passed: true,
        flaggedCount: 0,
        erasureCount: 1,
        gradedAt: now,
        updatedAt: now,
      ),
      responses: const [
        GradedResponse(
          id: 'r1',
          submissionId: 'sub1',
          questionNumber: 1,
          finalChoice: AnswerChoice.a,
          status: ResponseStatus.erasureDetected,
          confidence: 0.6,
          isCorrect: true,
          pointsEarned: 1,
          hasErasure: true,
          invalidatedByErasure: false,
        ),
        GradedResponse(
          id: 'r2',
          submissionId: 'sub1',
          questionNumber: 2,
          finalChoice: AnswerChoice.e,
          status: ResponseStatus.detected,
          confidence: 0.99,
          isCorrect: true,
          pointsEarned: 1,
        ),
      ],
    );

    final loadedSubs = await subRepo.listForExam(exam.id);
    expect(loadedSubs.length, 1);
    expect(loadedSubs.first.submission.erasureCount, 1);
    expect(loadedSubs.first.responses.first.hasErasure, isTrue);
    expect(loadedSubs.first.responses[1].finalChoice, AnswerChoice.e);
  });

  test('updating existing exam, student, and answer key preserves child records', () async {
    final appDb = await openInMemoryTestDatabase();
    addTearDown(appDb.close);

    final classRepo = ClassRepository(appDb);
    final examRepo = ExamRepository(appDb);
    final subRepo = SubmissionRepository(appDb);
    final exportRepo = ExportRepository(appDb);

    final cls = await classRepo.upsertClass(name: 'BSIT 3A');
    final student = await classRepo.upsertStudent(
      classId: cls.id,
      fullName: 'Dela Cruz, Juan',
      studentCode: '2026-001',
    );
    final exam = await examRepo.upsertExam(
      classId: cls.id,
      title: 'Midterm',
      totalItems: 2,
      sheetMode: SheetMode.omr,
      omrTemplateType: OmrTemplateType.items20,
      passingPercent: 75,
      defaultPoints: 1,
      examDate: DateTime(2026, 11, 25),
    );
    await examRepo.replaceAnswerKey(
      examId: exam.id,
      items: [
        AnswerKeyItem(
          id: 'k1',
          examId: exam.id,
          questionNumber: 1,
          correctChoice: AnswerChoice.a,
        ),
        AnswerKeyItem(
          id: 'k2',
          examId: exam.id,
          questionNumber: 2,
          correctChoice: AnswerChoice.b,
        ),
      ],
    );

    final now = DateTime(2026, 11, 25, 10);
    await subRepo.saveSubmission(
      submission: Submission(
        id: 'sub1',
        examId: exam.id,
        studentId: student.id,
        studentNameSnapshot: student.fullName,
        scanMode: SheetMode.omr,
        earnedPoints: 2,
        maxPoints: 2,
        percentage: 100,
        passed: true,
        flaggedCount: 0,
        gradedAt: now,
        updatedAt: now,
      ),
      responses: const [
        GradedResponse(
          id: 'r1',
          submissionId: 'sub1',
          questionNumber: 1,
          finalChoice: AnswerChoice.a,
          status: ResponseStatus.detected,
          confidence: 0.99,
          isCorrect: true,
          pointsEarned: 1,
        ),
      ],
    );
    await exportRepo.addRecord(
      ExportRecord(
        id: 'exp1',
        examId: exam.id,
        format: ExportFormat.csv,
        fileName: 'midterm.csv',
        filePath: '/tmp/midterm.csv',
        createdAt: now,
      ),
    );

    // Edit existing student -> must NOT fire ON DELETE SET NULL on submissions.student_id
    await classRepo.upsertStudent(
      id: student.id,
      classId: cls.id,
      fullName: 'Dela Cruz, Juan Jr.',
      studentCode: '2026-001B',
    );
    // Edit existing exam -> must NOT fire ON DELETE CASCADE on keys/submissions/exports
    await examRepo.upsertExam(
      id: exam.id,
      classId: cls.id,
      title: 'Midterm (Revised)',
      totalItems: 2,
      sheetMode: SheetMode.borderedColumns,
      omrTemplateType: OmrTemplateType.items50,
      passingPercent: 70,
      defaultPoints: 1,
      examDate: DateTime(2026, 11, 26),
    );

    final reloadedExam = await examRepo.getExam(exam.id);
    expect(reloadedExam?.title, 'Midterm (Revised)');
    expect(reloadedExam?.omrTemplateType, OmrTemplateType.items50);

    final keys = await examRepo.getAnswerKey(exam.id);
    expect(keys.length, 2);

    final subs = await subRepo.listForExam(exam.id);
    expect(subs.length, 1);
    expect(subs.first.submission.studentId, student.id);
    expect(subs.first.studentCode, '2026-001B');
    expect(subs.first.responses.length, 1);

    final exports = await exportRepo.listForExam(exam.id);
    expect(exports.length, 1);

    // Save upgraded answer key size atomically without wiping submissions or exports.
    await examRepo.replaceAnswerKey(
      examId: exam.id,
      items: [
        for (var q = 1; q <= 25; q++)
          AnswerKeyItem(
            id: 'k_up_$q',
            examId: exam.id,
            questionNumber: q,
            correctChoice: AnswerChoice.a,
          ),
      ],
      omrTemplateType: OmrTemplateType.items50,
    );
    final upgradedExam = await examRepo.getExam(exam.id);
    expect(upgradedExam?.totalItems, 25);
    expect(upgradedExam?.omrTemplateType, OmrTemplateType.items50);
    expect((await subRepo.listForExam(exam.id)).length, 1);
    expect((await exportRepo.listForExam(exam.id)).length, 1);
  });

  test('listForExam handles more than 1000 submissions without SQLite variable limit crash', () async {
    final appDb = await openInMemoryTestDatabase();
    addTearDown(appDb.close);

    final classRepo = ClassRepository(appDb);
    final examRepo = ExamRepository(appDb);
    final subRepo = SubmissionRepository(appDb);

    final cls = await classRepo.upsertClass(name: 'Large Lecture');
    final exam = await examRepo.upsertExam(
      classId: cls.id,
      title: 'Finals',
      totalItems: 1,
      sheetMode: SheetMode.omr,
      omrTemplateType: OmrTemplateType.items20,
      passingPercent: 75,
      defaultPoints: 1,
      examDate: DateTime(2026, 11, 25),
    );

    final now = DateTime.now().toUtc().toIso8601String();
    await appDb.db.transaction((txn) async {
      final batch = txn.batch();
      for (var i = 0; i < 1050; i++) {
        final sid = 'sub_$i';
        batch.insert('submissions', {
          'id': sid,
          'exam_id': exam.id,
          'student_id': null,
          'student_name_snapshot': 'Student $i',
          'scan_mode': 'omr',
          'image_path': null,
          'earned_points': 1.0,
          'max_points': 1.0,
          'percentage': 100.0,
          'passed': 1,
          'flagged_count': 0,
          'erasure_count': 0,
          'graded_at': now,
          'updated_at': now,
          'sync_status': 'local_only',
        });
        batch.insert('graded_responses', {
          'id': 'resp_$i',
          'submission_id': sid,
          'question_number': 1,
          'detected_choice': 'A',
          'final_choice': 'A',
          'status': 'detected',
          'confidence': 1.0,
          'is_correct': 1,
          'points_earned': 1.0,
          'manually_overridden': 0,
          'has_erasure': 0,
          'invalidated_by_erasure': 0,
        });
      }
      await batch.commit(noResult: true);
    });

    final loaded = await subRepo.listForExam(exam.id);
    expect(loaded.length, 1050);
    expect(loaded.every((s) => s.responses.length == 1), isTrue);
  });

  test('v1 to v3 database migration preserves seeded data and reconciles indexes across real onUpgrade', () async {
    final tmpDir = Directory.systemTemp.createTempSync('photograde_mig_');
    addTearDown(() => tmpDir.deleteSync(recursive: true));
    final dbPath = p.join(tmpDir.path, 'legacy.db');

    final v1Db = await databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
        onCreate: (d, _) async {
          await d.execute('''
            CREATE TABLE classes (id TEXT PRIMARY KEY, name TEXT NOT NULL, subject TEXT NOT NULL DEFAULT '', school_year TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL, updated_at TEXT NOT NULL, sync_status TEXT NOT NULL DEFAULT 'local_only')
          ''');
          await d.execute('''
            CREATE TABLE students (id TEXT PRIMARY KEY, class_id TEXT NOT NULL, student_code TEXT NOT NULL DEFAULT '', full_name TEXT NOT NULL, updated_at TEXT NOT NULL, sync_status TEXT NOT NULL DEFAULT 'local_only', FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE CASCADE)
          ''');
          await d.execute('''
            CREATE TABLE exams (id TEXT PRIMARY KEY, class_id TEXT NOT NULL, title TEXT NOT NULL, total_items INTEGER NOT NULL, sheet_mode TEXT NOT NULL, omr_template_id TEXT NOT NULL, passing_percent REAL NOT NULL, default_points REAL NOT NULL DEFAULT 1.0, exam_date TEXT NOT NULL, updated_at TEXT NOT NULL, sync_status TEXT NOT NULL DEFAULT 'local_only', FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE CASCADE)
          ''');
          await d.execute('''
            CREATE TABLE answer_key_items (id TEXT PRIMARY KEY, exam_id TEXT NOT NULL, question_number INTEGER NOT NULL, correct_choice TEXT NOT NULL, points REAL NOT NULL DEFAULT 1.0, UNIQUE(exam_id, question_number), FOREIGN KEY (exam_id) REFERENCES exams(id) ON DELETE CASCADE)
          ''');
          await d.execute('''
            CREATE TABLE submissions (id TEXT PRIMARY KEY, exam_id TEXT NOT NULL, student_id TEXT, student_name_snapshot TEXT NOT NULL, scan_mode TEXT NOT NULL, image_path TEXT, earned_points REAL NOT NULL, max_points REAL NOT NULL, percentage REAL NOT NULL, passed INTEGER NOT NULL, flagged_count INTEGER NOT NULL DEFAULT 0, graded_at TEXT NOT NULL, updated_at TEXT NOT NULL, sync_status TEXT NOT NULL DEFAULT 'local_only', FOREIGN KEY (exam_id) REFERENCES exams(id) ON DELETE CASCADE, FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE SET NULL)
          ''');
          await d.execute('''
            CREATE TABLE graded_responses (id TEXT PRIMARY KEY, submission_id TEXT NOT NULL, question_number INTEGER NOT NULL, detected_choice TEXT, final_choice TEXT, status TEXT NOT NULL, confidence REAL NOT NULL DEFAULT 1.0, is_correct INTEGER NOT NULL, points_earned REAL NOT NULL, manually_overridden INTEGER NOT NULL DEFAULT 0, UNIQUE(submission_id, question_number), FOREIGN KEY (submission_id) REFERENCES submissions(id) ON DELETE CASCADE)
          ''');
          await d.execute(
            'CREATE INDEX idx_students_class ON students(class_id, full_name)',
          );
          await d.execute(
            'CREATE INDEX idx_responses_sub ON graded_responses(submission_id)',
          );

          const now = '2026-11-25T10:00:00.000Z';
          await d.insert('classes', {
            'id': 'c1',
            'name': 'BSCS 1A',
            'created_at': now,
            'updated_at': now,
          });
          await d.insert('students', {
            'id': 'st1',
            'class_id': 'c1',
            'student_code': '2026-01',
            'full_name': 'Santos, Ana',
            'updated_at': now,
          });
          await d.insert('exams', {
            'id': 'ex1',
            'class_id': 'c1',
            'title': 'Legacy Quiz',
            'total_items': 1,
            'sheet_mode': 'omr',
            'omr_template_id': 'omr_20',
            'passing_percent': 75.0,
            'exam_date': now,
            'updated_at': now,
          });
          await d.insert('answer_key_items', {
            'id': 'ak1',
            'exam_id': 'ex1',
            'question_number': 1,
            'correct_choice': 'B',
            'points': 1.0,
          });
          await d.insert('submissions', {
            'id': 'sub1',
            'exam_id': 'ex1',
            'student_id': 'st1',
            'student_name_snapshot': 'Santos, Ana',
            'scan_mode': 'omr',
            'earned_points': 1.0,
            'max_points': 1.0,
            'percentage': 100.0,
            'passed': 1,
            'graded_at': now,
            'updated_at': now,
          });
          await d.insert('graded_responses', {
            'id': 'gr1',
            'submission_id': 'sub1',
            'question_number': 1,
            'detected_choice': 'B',
            'final_choice': 'B',
            'status': 'detected',
            'is_correct': 1,
            'points_earned': 1.0,
          });
        },
      ),
    );
    await v1Db.close();

    final v3Db = await databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: AppDatabase.databaseVersion,
        onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
        onUpgrade: (d, oldV, newV) => AppDatabase.migrateSchema(d, oldV, newV),
      ),
    );
    addTearDown(v3Db.close);

    final examCols = await v3Db.rawQuery('PRAGMA table_info(exams)');
    expect(
      examCols.map((r) => r['name']).toSet(),
      containsAll([
        'choice_count',
        'max_allowed_erasures',
        'sheet_columns',
        'rows_per_column',
        'calibration_json',
      ]),
    );

    final indexRows = await v3Db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'index'",
    );
    final indexNames = indexRows.map((r) => r['name'] as String).toSet();
    expect(indexNames, isNot(contains('idx_responses_sub')));
    expect(
      indexNames,
      containsAll([
        'idx_students_class',
        'idx_exams_updated',
        'idx_submissions_student',
        'idx_submissions_exam_student',
        'idx_exports_exam',
      ]),
    );

    final appDb = AppDatabase.forTesting(v3Db);
    final migratedExam = await ExamRepository(appDb).getExam('ex1');
    expect(migratedExam?.title, 'Legacy Quiz');
    expect(migratedExam?.choiceCount, 5);

    final migratedSubs = await SubmissionRepository(appDb).listForExam('ex1');
    expect(migratedSubs.length, 1);
    expect(migratedSubs.first.studentCode, '2026-01');
    expect(migratedSubs.first.submission.erasureCount, 0);
    expect(migratedSubs.first.responses.single.hasErasure, isFalse);
  });

  test('listClassSummaries, listExamsForClass, and getActiveExamResume aggregate LEFT JOIN counts accurately', () async {
    final appDb = await openInMemoryTestDatabase();
    addTearDown(appDb.close);

    final classRepo = ClassRepository(appDb);
    final examRepo = ExamRepository(appDb);
    final subRepo = SubmissionRepository(appDb);

    final emptyClass = await classRepo.upsertClass(name: 'Empty Class');
    final activeClass = await classRepo.upsertClass(name: 'BSCS 2A');
    final st1 = await classRepo.upsertStudent(
      classId: activeClass.id,
      fullName: 'Cruz, Ana',
      studentCode: '01',
    );
    final st2 = await classRepo.upsertStudent(
      classId: activeClass.id,
      fullName: 'Reyes, Ben',
      studentCode: '02',
    );

    final readyExam = await examRepo.upsertExam(
      classId: activeClass.id,
      title: 'Configured Exam',
      totalItems: 1,
      sheetMode: SheetMode.borderedColumns,
      omrTemplateType: OmrTemplateType.items20,
      passingPercent: 75,
      defaultPoints: 1,
      examDate: DateTime(2026, 11, 20),
    );
    await examRepo.replaceAnswerKey(
      examId: readyExam.id,
      items: [
        AnswerKeyItem(
          id: 'ak_ready',
          examId: readyExam.id,
          questionNumber: 1,
          correctChoice: AnswerChoice.a,
        ),
      ],
    );

    final now = DateTime.now().toUtc();
    await subRepo.saveSubmission(
      submission: Submission(
        id: 'sub_80',
        examId: readyExam.id,
        studentId: st1.id,
        studentNameSnapshot: st1.fullName,
        scanMode: SheetMode.borderedColumns,
        earnedPoints: 0.8,
        maxPoints: 1.0,
        percentage: 80.0,
        passed: true,
        flaggedCount: 0,
        gradedAt: now,
        updatedAt: now,
      ),
      responses: const [],
    );
    await subRepo.saveSubmission(
      submission: Submission(
        id: 'sub_100',
        examId: readyExam.id,
        studentId: st2.id,
        studentNameSnapshot: st2.fullName,
        scanMode: SheetMode.borderedColumns,
        earnedPoints: 1.0,
        maxPoints: 1.0,
        percentage: 100.0,
        passed: true,
        flaggedCount: 0,
        gradedAt: now,
        updatedAt: now,
      ),
      responses: const [],
    );

    // Create a newer exam without an answer key to confirm getActiveExamResume skips it.
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final draftExam = await examRepo.upsertExam(
      classId: activeClass.id,
      title: 'Unconfigured Draft',
      totalItems: 10,
      sheetMode: SheetMode.borderedColumns,
      omrTemplateType: OmrTemplateType.items20,
      passingPercent: 75,
      defaultPoints: 1,
      examDate: DateTime(2026, 11, 25),
    );

    final classSummaries = await classRepo.listClassSummaries();
    final emptySummary = classSummaries.firstWhere(
      (c) => c.schoolClass.id == emptyClass.id,
    );
    final activeSummary = classSummaries.firstWhere(
      (c) => c.schoolClass.id == activeClass.id,
    );
    expect(emptySummary.studentCount, 0);
    expect(emptySummary.examCount, 0);
    expect(emptySummary.averagePercent, isNull);
    expect(activeSummary.studentCount, 2);
    expect(activeSummary.examCount, 2);
    expect(activeSummary.averagePercent, closeTo(90.0, 0.01));

    final examSummaries = await examRepo.listExamsForClass(activeClass.id);
    final readySummary = examSummaries.firstWhere((e) => e.exam.id == readyExam.id);
    final draftSummary = examSummaries.firstWhere((e) => e.exam.id == draftExam.id);
    expect(readySummary.keyItemCount, 1);
    expect(readySummary.submissionCount, 2);
    expect(readySummary.averagePercent, closeTo(90.0, 0.01));
    expect(draftSummary.keyItemCount, 0);
    expect(draftSummary.submissionCount, 0);
    expect(draftSummary.averagePercent, isNull);

    final resume = await examRepo.getActiveExamResume();
    expect(resume, isNotNull);
    expect(resume!.exam.id, readyExam.id);
    expect(resume.className, 'BSCS 2A');
    expect(resume.keyItemCount, 1);
    expect(resume.submissionCount, 2);
    expect(resume.studentCount, 2);
  });
}
