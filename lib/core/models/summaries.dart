import 'db_codec.dart';
import 'exam.dart';
import 'school_class.dart';
import 'submission.dart';

/// Summary wrapper for class list cards.
class ClassSummary {
  const ClassSummary({
    required this.schoolClass,
    required this.studentCount,
    required this.examCount,
    this.averagePercent,
  });

  final SchoolClass schoolClass;
  final int studentCount;
  final int examCount;
  final double? averagePercent;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClassSummary &&
          schoolClass == other.schoolClass &&
          studentCount == other.studentCount &&
          examCount == other.examCount &&
          averagePercent == other.averagePercent;

  @override
  int get hashCode =>
      Object.hash(schoolClass, studentCount, examCount, averagePercent);
}

/// Active exam snapshot for the "Continue Grading" resume card on Classes Home.
class ActiveExamResume {
  const ActiveExamResume({
    required this.exam,
    required this.className,
    required this.keyItemCount,
    required this.submissionCount,
    required this.studentCount,
  });

  final Exam exam;
  final String className;
  final int keyItemCount;
  final int submissionCount;
  final int studentCount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ActiveExamResume &&
          exam == other.exam &&
          className == other.className &&
          keyItemCount == other.keyItemCount &&
          submissionCount == other.submissionCount &&
          studentCount == other.studentCount;

  @override
  int get hashCode =>
      Object.hash(exam, className, keyItemCount, submissionCount, studentCount);
}

/// Summary wrapper for exam list cards.
class ExamSummary {
  const ExamSummary({
    required this.exam,
    required this.keyItemCount,
    required this.submissionCount,
    required this.averagePercent,
  });

  final Exam exam;
  final int keyItemCount;
  final int submissionCount;
  final double? averagePercent;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExamSummary &&
          exam == other.exam &&
          keyItemCount == other.keyItemCount &&
          submissionCount == other.submissionCount &&
          averagePercent == other.averagePercent;

  @override
  int get hashCode =>
      Object.hash(exam, keyItemCount, submissionCount, averagePercent);
}

/// Submission bundled with its per-question responses.
class SubmissionWithResponses {
  const SubmissionWithResponses({
    required this.submission,
    required this.responses,
    this.studentCode = '',
  });

  final Submission submission;
  final List<GradedResponse> responses;
  final String studentCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubmissionWithResponses &&
          submission == other.submission &&
          studentCode == other.studentCode &&
          DbCodec.listEquals(responses, other.responses);

  @override
  int get hashCode =>
      Object.hash(submission, studentCode, Object.hashAll(responses));
}
