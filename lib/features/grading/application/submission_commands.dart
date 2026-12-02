import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/entities.dart';
import '../../../core/providers.dart';

final submissionCommandsProvider = Provider<SubmissionCommands>(
  SubmissionCommands.new,
);

/// Centralizes graded paper saves, deletions, and undo restores + cache invalidation.
class SubmissionCommands {
  SubmissionCommands(this._ref);

  final Ref _ref;

  Future<SubmissionWithResponses?> getSubmission(String submissionId) {
    return _ref.read(submissionRepositoryProvider).getSubmission(submissionId);
  }

  Future<Submission?> findExistingForStudent({
    required String examId,
    required String studentId,
    String? excludeSubmissionId,
  }) {
    return _ref
        .read(submissionRepositoryProvider)
        .findExistingForStudent(
          examId: examId,
          studentId: studentId,
          excludeSubmissionId: excludeSubmissionId,
        );
  }

  Future<void> saveSubmission({
    required Exam exam,
    required Submission submission,
    required List<GradedResponse> responses,
    String? replaceSubmissionId,
  }) async {
    await _ref
        .read(submissionRepositoryProvider)
        .saveSubmission(
          submission: submission,
          responses: responses,
          replaceSubmissionId: replaceSubmissionId,
        );
    _invalidateSubmissions(exam);
  }

  Future<void> deleteSubmission({
    required Exam exam,
    required String submissionId,
  }) async {
    await _ref.read(submissionRepositoryProvider).deleteSubmission(submissionId);
    _invalidateSubmissions(exam);
  }

  Future<void> restoreSubmission({
    required Exam exam,
    required Submission submission,
    required List<GradedResponse> responses,
  }) {
    return saveSubmission(
      exam: exam,
      submission: submission,
      responses: responses,
    );
  }

  void _invalidateSubmissions(Exam exam) {
    _ref.invalidate(examSubmissionsProvider(exam.id));
    _ref.invalidate(classExamsProvider(exam.classId));
    _ref.invalidate(classSummariesProvider);
    _ref.invalidate(activeExamResumeProvider);
  }
}
