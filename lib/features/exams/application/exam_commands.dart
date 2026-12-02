import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/entities.dart';
import '../../../core/models/enums.dart';
import '../../../core/providers.dart';

final examCommandsProvider = Provider<ExamCommands>(ExamCommands.new);

/// Centralizes exam settings, calibration, and answer-key mutations + invalidations.
class ExamCommands {
  ExamCommands(this._ref);

  final Ref _ref;

  Future<Exam> upsertExam({
    String? id,
    required String classId,
    required String title,
    required int totalItems,
    required SheetMode sheetMode,
    required OmrTemplateType omrTemplateType,
    required double passingPercent,
    required double defaultPoints,
    required DateTime examDate,
    int choiceCount = 5,
    int? maxAllowedErasures = 0,
    int sheetColumns = 3,
    int rowsPerColumn = 20,
    String? calibrationJson,
  }) async {
    final saved = await _ref
        .read(examRepositoryProvider)
        .upsertExam(
          id: id,
          classId: classId,
          title: title,
          totalItems: totalItems,
          sheetMode: sheetMode,
          omrTemplateType: omrTemplateType,
          passingPercent: passingPercent,
          defaultPoints: defaultPoints,
          examDate: examDate,
          choiceCount: choiceCount,
          maxAllowedErasures: maxAllowedErasures,
          sheetColumns: sheetColumns,
          rowsPerColumn: rowsPerColumn,
          calibrationJson: calibrationJson,
        );
    _invalidateExamSummary(classId: classId, examId: saved.id);
    _ref.invalidate(classSummariesProvider);
    return saved;
  }

  Future<void> deleteExam({
    required String classId,
    required String examId,
  }) async {
    await _ref.read(examRepositoryProvider).deleteExam(examId);
    _invalidateExamSummary(classId: classId, examId: examId);
    _ref.invalidate(classSummariesProvider);
    _ref.invalidate(examAnswerKeyProvider(examId));
    _ref.invalidate(examSubmissionsProvider(examId));
    _ref.invalidate(examExportsProvider(examId));
  }

  Future<void> saveAnswerKey({
    required Exam exam,
    required List<AnswerKeyItem> items,
    OmrTemplateType? omrTemplateType,
  }) async {
    await _ref
        .read(examRepositoryProvider)
        .replaceAnswerKey(
          examId: exam.id,
          items: items,
          omrTemplateType: omrTemplateType,
        );
    _ref.invalidate(examAnswerKeyProvider(exam.id));
    _invalidateExamSummary(classId: exam.classId, examId: exam.id);
  }

  Future<void> updateSheetMode({
    required Exam exam,
    required SheetMode sheetMode,
  }) async {
    await _ref
        .read(examRepositoryProvider)
        .updateExamSheetMode(examId: exam.id, sheetMode: sheetMode);
    _invalidateExamSummary(classId: exam.classId, examId: exam.id);
  }

  Future<void> updateCalibration({
    required Exam exam,
    required String? calibrationJson,
  }) async {
    await _ref
        .read(examRepositoryProvider)
        .updateExamCalibration(
          examId: exam.id,
          calibrationJson: calibrationJson,
        );
    _invalidateExamSummary(classId: exam.classId, examId: exam.id);
  }

  void _invalidateExamSummary({
    required String classId,
    required String examId,
  }) {
    _ref.invalidate(examDetailProvider(examId));
    _ref.invalidate(classExamsProvider(classId));
    _ref.invalidate(allExamsProvider);
    _ref.invalidate(activeExamResumeProvider);
  }
}
