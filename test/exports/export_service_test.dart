import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photograde/core/database/repositories.dart';
import 'package:photograde/core/errors/app_failure.dart';
import 'package:photograde/core/models/entities.dart';
import 'package:photograde/core/models/enums.dart';
import 'package:photograde/features/exports/export_service.dart';

import '../helpers/test_database.dart';

class _FailingExportRepository extends ExportRepository {
  _FailingExportRepository(super.database);

  @override
  Future<void> addRecord(ExportRecord record) {
    return Future<void>.error(StateError('Simulated DB write failure'));
  }
}

void main() {
  test('ExportService writes CSV/XLSX/PDF files with collision-safe unique names and persists typed records', () async {
    final appDb = await openInMemoryTestDatabase();
    addTearDown(appDb.close);

    final tmpDir = Directory.systemTemp.createTempSync('photograde_export_srv_');
    addTearDown(() {
      if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
    });

    final classRepo = ClassRepository(appDb);
    final examRepo = ExamRepository(appDb);
    final exportRepo = ExportRepository(appDb);
    final service = ExportService(exportRepo);

    final cls = await classRepo.upsertClass(name: 'BSCS 1A');
    final exam = await examRepo.upsertExam(
      classId: cls.id,
      title: 'Quiz: 1/2',
      totalItems: 1,
      sheetMode: SheetMode.borderedColumns,
      omrTemplateType: OmrTemplateType.items20,
      passingPercent: 75,
      defaultPoints: 1,
      examDate: DateTime(2026, 12, 1),
    );
    final key = [
      AnswerKeyItem(
        id: 'k1',
        examId: exam.id,
        questionNumber: 1,
        correctChoice: AnswerChoice.a,
      ),
    ];

    final r1 = await service.generateAndSave(
      format: ExportFormat.csv,
      schoolClass: cls,
      exam: exam,
      answerKey: key,
      submissions: const [],
      targetDirectory: tmpDir,
    );
    final r2 = await service.generateAndSave(
      format: ExportFormat.csv,
      schoolClass: cls,
      exam: exam,
      answerKey: key,
      submissions: const [],
      targetDirectory: tmpDir,
    );
    final r3 = await service.generateAndSave(
      format: ExportFormat.xlsx,
      schoolClass: cls,
      exam: exam,
      answerKey: key,
      submissions: const [],
      targetDirectory: tmpDir,
    );
    final r4 = await service.generateAndSave(
      format: ExportFormat.pdf,
      schoolClass: cls,
      exam: exam,
      answerKey: key,
      submissions: const [],
      targetDirectory: tmpDir,
    );

    expect(r1.format, ExportFormat.csv);
    expect(r3.format, ExportFormat.xlsx);
    expect(r4.format, ExportFormat.pdf);
    expect(r1.filePath, isNot(r2.filePath));
    expect(File(r1.filePath).existsSync(), isTrue);
    expect(File(r2.filePath).existsSync(), isTrue);
    expect(File(r3.filePath).existsSync(), isTrue);
    expect(File(r4.filePath).existsSync(), isTrue);

    final saved = await exportRepo.listForExam(exam.id);
    expect(saved.length, 4);
    expect(saved.map((e) => e.format).toSet(), {
      ExportFormat.csv,
      ExportFormat.xlsx,
      ExportFormat.pdf,
    });
  });

  test('ExportService deletes orphaned export file and throws ExportWriteFailure when DB insert fails', () async {
    final appDb = await openInMemoryTestDatabase();
    addTearDown(appDb.close);

    final tmpDir = Directory.systemTemp.createTempSync('photograde_export_fail_');
    addTearDown(() {
      if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
    });

    final classRepo = ClassRepository(appDb);
    final examRepo = ExamRepository(appDb);
    final cls = await classRepo.upsertClass(name: 'BSIT 2B');
    final exam = await examRepo.upsertExam(
      classId: cls.id,
      title: 'Finals',
      totalItems: 1,
      sheetMode: SheetMode.borderedColumns,
      omrTemplateType: OmrTemplateType.items20,
      passingPercent: 75,
      defaultPoints: 1,
      examDate: DateTime(2026, 12, 1),
    );
    final failingService = ExportService(_FailingExportRepository(appDb));

    await expectLater(
      failingService.generateAndSave(
        format: ExportFormat.csv,
        schoolClass: cls,
        exam: exam,
        answerKey: const [],
        submissions: const [],
        targetDirectory: tmpDir,
      ),
      throwsA(isA<ExportWriteFailure>()),
    );
    expect(tmpDir.listSync(), isEmpty);
  });
}
