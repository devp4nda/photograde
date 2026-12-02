import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import '../../core/errors/app_failure.dart';
import '../../core/models/entities.dart';
import '../../core/utils/score_format.dart';
import 'grade_export_dataset.dart';

class ExcelGradeExporter implements GradeExporter {
  @override
  Uint8List exportDataset(GradeExportDataset dataset) {
    final exam = dataset.exam;
    final schoolClass = dataset.schoolClass;
    final answerKey = dataset.answerKey;
    final analytics = dataset.analytics;
    final activeChoices = dataset.activeChoices;

    final workbook = Excel.createExcel();
    workbook.rename('Sheet1', 'Grades Summary');

    // Sheet 1: Grades Summary
    final summary = workbook['Grades Summary'];
    summary.appendRow([
      TextCellValue('Class'),
      TextCellValue(schoolClass?.name ?? ''),
      TextCellValue('Exam'),
      TextCellValue(exam.title),
      TextCellValue('Date'),
      TextCellValue(DateFormat('yyyy-MM-dd').format(exam.examDate)),
    ]);
    summary.appendRow([
      TextCellValue('Graded'),
      IntCellValue(analytics.gradedCount),
      TextCellValue('Average %'),
      DoubleCellValue(analytics.averagePercent),
      TextCellValue('Pass Rate %'),
      DoubleCellValue(analytics.passRatePercent),
      TextCellValue('Erasure Rule'),
      TextCellValue(exam.erasurePolicyLabel),
    ]);
    summary.appendRow([TextCellValue('')]);
    summary.appendRow([
      TextCellValue('Student ID'),
      TextCellValue('Student Name'),
      TextCellValue('Score'),
      TextCellValue('Max Score'),
      TextCellValue('Percentage (%)'),
      TextCellValue('Result'),
      TextCellValue('Erasures'),
      TextCellValue('Graded At'),
    ]);

    for (final item in dataset.submissions) {
      final sub = item.submission;
      summary.appendRow([
        TextCellValue(item.studentCode),
        TextCellValue(sub.studentNameSnapshot),
        DoubleCellValue(sub.earnedPoints),
        DoubleCellValue(sub.maxPoints),
        DoubleCellValue(sub.percentage),
        TextCellValue(GradeFormatter.resultLabel(sub.passed)),
        IntCellValue(sub.erasureCount),
        TextCellValue(DateFormat('yyyy-MM-dd HH:mm').format(sub.gradedAt)),
      ]);
    }

    // Sheet 2: Student Responses Matrix
    final matrix = workbook['Student Responses'];
    matrix.appendRow([
      TextCellValue('Student ID'),
      TextCellValue('Student Name'),
      for (final k in answerKey) TextCellValue('Q${k.questionNumber}'),
    ]);
    matrix.appendRow([
      TextCellValue('KEY'),
      TextCellValue('Answer Key'),
      for (final k in answerKey) TextCellValue(k.correctChoice.label),
    ]);
    for (final item in dataset.submissions) {
      final byQ = dataset.responsesBySubmission[item.submission.id] ?? const {};
      matrix.appendRow([
        TextCellValue(item.studentCode),
        TextCellValue(item.submission.studentNameSnapshot),
        for (final k in answerKey)
          TextCellValue(GradeFormatter.responseCell(byQ[k.questionNumber])),
      ]);
    }

    // Sheet 3: Item Analysis
    final analysis = workbook['Item Analysis'];
    analysis.appendRow([
      TextCellValue('Question #'),
      TextCellValue('Correct Choice'),
      TextCellValue('Points'),
      TextCellValue('Correct Count'),
      TextCellValue('Total Papers'),
      TextCellValue('% Correct'),
      for (final c in activeChoices) TextCellValue(c.label),
      TextCellValue('Blank'),
    ]);
    for (final stat in analytics.itemStats) {
      analysis.appendRow([
        IntCellValue(stat.questionNumber),
        TextCellValue(stat.correctChoice.label),
        DoubleCellValue(stat.points),
        IntCellValue(stat.correctCount),
        IntCellValue(stat.totalSubmissions),
        DoubleCellValue(roundTo(stat.correctPercent, 1)),
        for (final c in activeChoices) IntCellValue(stat.choiceCounts[c] ?? 0),
        IntCellValue(stat.blankCount),
      ]);
    }

    final encoded = workbook.save();
    if (encoded == null || encoded.isEmpty) {
      throw const ExportWriteFailure('Failed to encode Excel workbook.');
    }
    return Uint8List.fromList(encoded);
  }

  Uint8List export({
    required SchoolClass schoolClass,
    required Exam exam,
    required List<AnswerKeyItem> answerKey,
    required List<SubmissionWithResponses> submissions,
  }) {
    final dataset = GradeExportDataset.build(
      schoolClass: schoolClass,
      exam: exam,
      answerKey: answerKey,
      submissions: submissions,
    );
    return exportDataset(dataset);
  }
}
