import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photograde/core/models/entities.dart';
import 'package:photograde/core/models/enums.dart';
import 'package:photograde/core/utils/score_format.dart';
import 'package:photograde/features/exports/csv_exporter.dart';
import 'package:photograde/features/exports/excel_exporter.dart';
import 'package:photograde/features/exports/grade_export_dataset.dart';
import 'package:photograde/features/exports/pdf_report_exporter.dart';

void main() {
  final now = DateTime(2026, 11, 25, 10, 30);
  final schoolClass = SchoolClass(
    id: 'c1',
    name: 'Grade 10 - Newton',
    subject: 'Mathematics',
    schoolYear: '2026-2027',
    createdAt: now,
    updatedAt: now,
  );
  final exam = Exam(
    id: 'e1',
    classId: 'c1',
    title: 'Midterm Quiz',
    totalItems: 2,
    sheetMode: SheetMode.borderedColumns,
    omrTemplateType: OmrTemplateType.items50,
    passingPercent: 75,
    defaultPoints: 1,
    examDate: now,
    updatedAt: now,
    choiceCount: 5,
    maxAllowedErasures: 2,
  );
  const key = [
    AnswerKeyItem(
      id: 'k1',
      examId: 'e1',
      questionNumber: 1,
      correctChoice: AnswerChoice.a,
      points: 1,
    ),
    AnswerKeyItem(
      id: 'k2',
      examId: 'e1',
      questionNumber: 2,
      correctChoice: AnswerChoice.e,
      points: 1,
    ),
  ];
  final submissions = [
    SubmissionWithResponses(
      studentCode: '2026-01',
      submission: Submission(
        id: 's1',
        examId: 'e1',
        studentNameSnapshot: 'Cruz, Ana',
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
          submissionId: 's1',
          questionNumber: 1,
          finalChoice: AnswerChoice.a,
          status: ResponseStatus.detected,
          confidence: 0.99,
          isCorrect: true,
          pointsEarned: 1,
        ),
        GradedResponse(
          id: 'r2',
          submissionId: 's1',
          questionNumber: 2,
          finalChoice: AnswerChoice.e,
          status: ResponseStatus.erasureDetected,
          confidence: 0.65,
          isCorrect: true,
          pointsEarned: 1,
          hasErasure: true,
        ),
      ],
    ),
  ];

  test('CsvGradeExporter emits UTF-8 BOM, Erasures, and A–E columns', () {
    final bytes = CsvGradeExporter().export(
      exam: exam,
      answerKey: key,
      submissions: submissions,
    );
    expect(bytes.take(3).toList(), [0xEF, 0xBB, 0xBF]);
    final text = utf8.decode(bytes);
    expect(
      text,
      contains('Student ID,Student Name,Score,Max Score,Percentage,Result,Erasures,Q1,Q2'),
    );
    expect(text, contains('2026-01,"Cruz, Ana",2,2,100.0%,PASS,1,A,E'));
  });

  test('ExcelGradeExporter creates valid 3-sheet .xlsx workbook with E column', () {
    final bytes = ExcelGradeExporter().export(
      schoolClass: schoolClass,
      exam: exam,
      answerKey: key,
      submissions: submissions,
    );
    final decoded = Excel.decodeBytes(bytes);
    expect(
      decoded.tables.keys,
      containsAll(['Grades Summary', 'Student Responses', 'Item Analysis']),
    );
    expect(decoded['Grades Summary'].rows.length, greaterThanOrEqualTo(5));
    expect(decoded['Student Responses'].rows.length, 3);
    expect(decoded['Item Analysis'].rows.length, 3);
    // Item Analysis header includes A..E + Blank -> 12 columns
    expect(decoded['Item Analysis'].rows.first.length, 12);
  });

  test('PdfGradeReportExporter outputs valid PDF bytes', () async {
    final bytes = await PdfGradeReportExporter().export(
      schoolClass: schoolClass,
      exam: exam,
      answerKey: key,
      submissions: submissions,
    );
    expect(bytes.length, greaterThan(500));
    expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
  });

  test('CsvGradeExporter neutralizes formula-injection cells and PdfGradeReportExporter handles 0 submissions', () async {
    final dangerousSub = SubmissionWithResponses(
      studentCode: '=1+1',
      submission: Submission(
        id: 's_inj',
        examId: 'e1',
        studentNameSnapshot: '+cmd|calc',
        scanMode: SheetMode.borderedColumns,
        earnedPoints: 0,
        maxPoints: 2,
        percentage: 0,
        passed: false,
        flaggedCount: 0,
        gradedAt: now,
        updatedAt: now,
      ),
      responses: const [],
    );
    final csvText = utf8.decode(
      CsvGradeExporter().export(
        exam: exam,
        answerKey: key,
        submissions: [dangerousSub],
      ),
    );
    expect(csvText, contains("'=1+1"));
    expect(csvText, contains("'+cmd|calc"));

    final emptyPdf = await PdfGradeReportExporter().export(
      schoolClass: schoolClass,
      exam: exam,
      answerKey: key,
      submissions: const [],
    );
    expect(ascii.decode(emptyPdf.take(5).toList()), '%PDF-');
  });

  test('GradeExportDataset sorts deterministically, emits INV/blank cells, 4-choice Excel columns, and formats 2.25 pts', () {
    expect(formatPoints(2.25), '2.25');
    expect(formatPoints(2.50), '2.5');
    expect(formatPoints(2.0), '2');

    final exam4 = exam.copyWith(choiceCount: 4);
    SubmissionWithResponses buildSub(
      String id,
      String code,
      String name,
      DateTime gradedAt,
      List<GradedResponse> resps,
    ) {
      return SubmissionWithResponses(
        studentCode: code,
        submission: Submission(
          id: id,
          examId: exam4.id,
          studentNameSnapshot: name,
          scanMode: SheetMode.borderedColumns,
          earnedPoints: 1,
          maxPoints: 2,
          percentage: 50,
          passed: false,
          flaggedCount: 0,
          erasureCount: resps.any((r) => r.invalidatedByErasure) ? 1 : 0,
          gradedAt: gradedAt,
          updatedAt: gradedAt,
        ),
        responses: resps,
      );
    }

    final unsorted = [
      buildSub('s_z', '2026-02', 'Zulu, Leo', DateTime(2026, 11, 25, 11), const []),
      buildSub('s_a2', '2026-01', 'Alpha, Bea', DateTime(2026, 11, 25, 12), [
        GradedResponse(
          id: 'r1',
          submissionId: 's_a2',
          questionNumber: 1,
          detectedChoice: AnswerChoice.a,
          finalChoice: AnswerChoice.a,
          status: ResponseStatus.erasureDetected,
          confidence: 0.9,
          isCorrect: false,
          pointsEarned: 0,
          hasErasure: true,
          invalidatedByErasure: true,
        ),
      ]),
      buildSub('s_a1', '2026-01', 'Alpha, Bea', DateTime(2026, 11, 25, 9), const []),
    ];

    final dataset = GradeExportDataset.build(
      schoolClass: schoolClass,
      exam: exam4,
      answerKey: key,
      submissions: unsorted,
    );
    expect(
      dataset.submissions.map((s) => s.submission.id).toList(),
      ['s_a1', 's_a2', 's_z'],
    );

    final csvText = utf8.decode(CsvGradeExporter().exportDataset(dataset));
    expect(csvText, contains('2026-01,"Alpha, Bea",1,2,50.0%,FAIL,0,-,-'));
    expect(csvText, contains('2026-01,"Alpha, Bea",1,2,50.0%,FAIL,1,INV,-'));

    final xlsx = Excel.decodeBytes(ExcelGradeExporter().exportDataset(dataset));
    // 4-choice Item Analysis header includes A..D + Blank -> 11 columns
    expect(xlsx['Item Analysis'].rows.first.length, 11);
  });
}
