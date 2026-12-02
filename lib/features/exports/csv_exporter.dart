import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';

import '../../core/models/entities.dart';
import '../../core/utils/score_format.dart';
import 'grade_export_dataset.dart';

class CsvGradeExporter implements GradeExporter {
  @override
  Uint8List exportDataset(GradeExportDataset dataset) {
    final answerKey = dataset.answerKey;
    final rows = <List<dynamic>>[
      [
        'Student ID',
        'Student Name',
        'Score',
        'Max Score',
        'Percentage',
        'Result',
        'Erasures',
        for (final k in answerKey) 'Q${k.questionNumber}',
      ],
    ];

    for (final item in dataset.submissions) {
      final sub = item.submission;
      final byQ = dataset.responsesBySubmission[sub.id] ?? const {};
      rows.add([
        _sanitizeCsvCell(item.studentCode),
        _sanitizeCsvCell(sub.studentNameSnapshot),
        formatPoints(sub.earnedPoints),
        formatPoints(sub.maxPoints),
        formatPercent(sub.percentage),
        GradeFormatter.resultLabel(sub.passed),
        sub.erasureCount,
        for (final k in answerKey)
          GradeFormatter.responseCell(byQ[k.questionNumber]),
      ]);
    }

    final csvString = Csv(addBom: true).encode(rows);
    return Uint8List.fromList(utf8.encode(csvString));
  }

  Uint8List export({
    required Exam exam,
    required List<AnswerKeyItem> answerKey,
    required List<SubmissionWithResponses> submissions,
  }) {
    final dataset = GradeExportDataset.build(
      exam: exam,
      answerKey: answerKey,
      submissions: submissions,
    );
    return exportDataset(dataset);
  }

  static String _sanitizeCsvCell(String value) {
    if (value.isEmpty) return value;
    final first = value[0];
    if (first == '=' ||
        first == '+' ||
        first == '-' ||
        first == '@' ||
        first == '\t' ||
        first == '\r') {
      return "'$value";
    }
    return value;
  }
}
