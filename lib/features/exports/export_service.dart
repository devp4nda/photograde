import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/repositories.dart';
import '../../core/errors/app_failure.dart';
import '../../core/models/entities.dart';
import '../../core/models/enums.dart';
import 'csv_exporter.dart';
import 'excel_exporter.dart';
import 'grade_export_dataset.dart';
import 'pdf_report_exporter.dart';

export '../../core/models/enums.dart' show ExportFormat;

const _uuid = Uuid();

class ExportService {
  ExportService(
    this._exportRepository, {
    CsvGradeExporter? csvExporter,
    ExcelGradeExporter? excelExporter,
    PdfGradeReportExporter? pdfExporter,
  }) : _exporters = {
         ExportFormat.csv: csvExporter ?? CsvGradeExporter(),
         ExportFormat.xlsx: excelExporter ?? ExcelGradeExporter(),
         ExportFormat.pdf: pdfExporter ?? PdfGradeReportExporter(),
       };

  final ExportRepository _exportRepository;
  final Map<ExportFormat, GradeExporter> _exporters;

  Future<ExportRecord> generateAndSave({
    required ExportFormat format,
    required SchoolClass schoolClass,
    required Exam exam,
    required List<AnswerKeyItem> answerKey,
    required List<SubmissionWithResponses> submissions,
    Directory? targetDirectory,
  }) async {
    final dataset = GradeExportDataset.build(
      schoolClass: schoolClass,
      exam: exam,
      answerKey: answerKey,
      submissions: submissions,
    );

    final exporter = _exporters[format];
    if (exporter == null) {
      throw ExportWriteFailure('Unsupported export format: ${format.label}.');
    }

    final List<int> bytes;
    try {
      bytes = await exporter.exportDataset(dataset);
    } on AppFailure {
      rethrow;
    } catch (e, st) {
      throw ExportWriteFailure(
        'Failed to generate ${format.label} export.',
        cause: e,
        stackTrace: st,
      );
    }

    final dir =
        targetDirectory ??
        Directory(
          p.join((await getApplicationDocumentsDirectory()).path, 'exports'),
        );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final now = DateTime.now();
    final recordId = _uuid.v4();
    final shortId = recordId.substring(0, 4);
    final safeTitle = exam.title
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(now);
    final fileName =
        '${safeTitle.isEmpty ? 'PhotoGrade' : safeTitle}_${stamp}_$shortId.${format.extension}';
    final filePath = p.join(dir.path, fileName);

    final outFile = File(filePath);
    try {
      await outFile.writeAsBytes(bytes, flush: true);
      final record = ExportRecord(
        id: recordId,
        examId: exam.id,
        format: format,
        fileName: fileName,
        filePath: filePath,
        createdAt: now,
      );
      await _exportRepository.addRecord(record);
      return record;
    } catch (e, st) {
      try {
        if (await outFile.exists()) {
          await outFile.delete();
        }
      } on Object catch (_) {}
      throw ExportWriteFailure(
        'Could not save export file "$fileName".',
        cause: e,
        stackTrace: st,
      );
    }
  }
}
