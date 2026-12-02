import 'dart:async';
import 'dart:typed_data';

import '../../core/models/entities.dart';
import '../../core/models/enums.dart';
import '../grading/scoring_engine.dart';

/// Shared normalized dataset consumed consistently by CSV, Excel, and PDF exporters.
class GradeExportDataset {
  const GradeExportDataset({
    required this.exam,
    required this.answerKey,
    required this.submissions,
    required this.responsesBySubmission,
    required this.activeChoices,
    required this.analytics,
    this.schoolClass,
  });

  final SchoolClass? schoolClass;
  final Exam exam;
  final List<AnswerKeyItem> answerKey;
  final List<SubmissionWithResponses> submissions;
  final Map<String, Map<int, GradedResponse>> responsesBySubmission;
  final List<AnswerChoice> activeChoices;
  final ExamAnalytics analytics;

  factory GradeExportDataset.build({
    SchoolClass? schoolClass,
    required Exam exam,
    required List<AnswerKeyItem> answerKey,
    required List<SubmissionWithResponses> submissions,
  }) {
    final sortedKey = [...answerKey]
      ..sort((a, b) => a.questionNumber.compareTo(b.questionNumber));

    final sortedSubs = [...submissions]
      ..sort((a, b) {
        final nameCmp = a.submission.studentNameSnapshot.toLowerCase().compareTo(
          b.submission.studentNameSnapshot.toLowerCase(),
        );
        if (nameCmp != 0) return nameCmp;
        final codeCmp = a.studentCode.toLowerCase().compareTo(
          b.studentCode.toLowerCase(),
        );
        if (codeCmp != 0) return codeCmp;
        return a.submission.gradedAt.compareTo(b.submission.gradedAt);
      });

    final bySubmission = <String, Map<int, GradedResponse>>{
      for (final item in sortedSubs)
        item.submission.id: {
          for (final resp in item.responses) resp.questionNumber: resp,
        },
    };

    final analytics = ScoringEngine.computeAnalytics(
      answerKey: sortedKey,
      submissions: sortedSubs,
      choiceCount: exam.choiceCount,
    );

    return GradeExportDataset(
      schoolClass: schoolClass,
      exam: exam,
      answerKey: sortedKey,
      submissions: sortedSubs,
      responsesBySubmission: bySubmission,
      activeChoices: AnswerChoice.forCount(exam.choiceCount),
      analytics: analytics,
    );
  }
}

/// Shared cell formatting rules across all exported grade reports.
class GradeFormatter {
  const GradeFormatter._();

  static String responseCell(GradedResponse? response) {
    if (response == null) return '-';
    if (response.invalidatedByErasure) return 'INV';
    return response.finalChoice?.label ?? '-';
  }

  static String resultLabel(bool passed) => passed ? 'PASS' : 'FAIL';
}

/// Common exporter contract implemented by CSV, Excel, and PDF exporters.
abstract interface class GradeExporter {
  FutureOr<Uint8List> exportDataset(GradeExportDataset dataset);
}
