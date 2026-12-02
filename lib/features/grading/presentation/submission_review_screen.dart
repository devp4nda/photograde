import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/entities.dart';
import '../../../core/models/enums.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/status_views.dart';
import '../../classes/application/class_commands.dart';
import '../../classes/presentation/widgets/student_form_dialog.dart';
import '../application/submission_commands.dart';
import '../application/submission_review_controller.dart';
import '../domain/scan_review_queue.dart';
import '../scoring_engine.dart';
import 'widgets/graded_response_card.dart';
import 'widgets/review_footer_bar.dart';
import 'widgets/review_score_summary_bar.dart';
import 'widgets/sheet_preview_header.dart';
import 'widgets/student_picker_sheet.dart';

export '../domain/scan_review_queue.dart';

const _uuid = Uuid();

class SubmissionReviewScreen extends ConsumerStatefulWidget {
  const SubmissionReviewScreen({
    super.key,
    required this.examId,
    this.queue,
    this.submissionId,
  });

  final String examId;
  final ScanReviewQueue? queue;
  final String? submissionId;

  @override
  ConsumerState<SubmissionReviewScreen> createState() =>
      _SubmissionReviewScreenState();
}

class _SubmissionReviewScreenState
    extends ConsumerState<SubmissionReviewScreen> {
  final SubmissionReviewController _ctrl = SubmissionReviewController();
  bool _initScheduled = false;
  bool _saving = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _initSession({
    required Exam exam,
    required List<AnswerKeyItem> answerKey,
    required List<Student> students,
    required List<SubmissionWithResponses> existingSubs,
  }) async {
    if (widget.submissionId != null) {
      try {
        final loaded = await ref
            .read(submissionCommandsProvider)
            .getSubmission(widget.submissionId!);
        if (!mounted) return;
        if (loaded == null) {
          _ctrl.setInitError('Submission not found.');
          return;
        }
        _ctrl.initFromSubmission(loaded: loaded, students: students);
        unawaited(_ctrl.refreshImageAssets());
      } on Object catch (e) {
        if (mounted) {
          _ctrl.setInitError('Could not load submission: $e');
        }
      }
      return;
    }

    final providerQueue = ref.read(activeScanReviewQueueProvider);
    final resolvedQueue =
        widget.queue ??
        (providerQueue?.examId == exam.id ? providerQueue : null);
    if (resolvedQueue != null && resolvedQueue.drafts.isNotEmpty) {
      if (providerQueue?.examId == exam.id) {
        final container = ProviderScope.containerOf(context, listen: false);
        unawaited(
          Future<void>(() {
            container.read(activeScanReviewQueueProvider.notifier).clear();
          }),
        );
      }
      _ctrl.initFromQueue(
        exam: exam,
        answerKey: answerKey,
        students: students,
        existingSubs: existingSubs,
        queue: resolvedQueue,
      );
      unawaited(_ctrl.refreshImageAssets());
      return;
    }

    _ctrl.setInitError('No scanned paper data available to review.');
  }

  @override
  Widget build(BuildContext context) {
    final examAsync = ref.watch(examDetailProvider(widget.examId));
    final keyAsync = ref.watch(examAnswerKeyProvider(widget.examId));
    final cs = Theme.of(context).colorScheme;

    return NyAsyncScaffold<Exam>(
      value: examAsync,
      title: 'Review Paper',
      notFoundMessage: 'Exam not found.',
      onRetry: () => ref.invalidate(examDetailProvider(widget.examId)),
      builder: (exam) {
        final studentsAsync = ref.watch(classStudentsProvider(exam.classId));
        final subsAsync = ref.watch(examSubmissionsProvider(exam.id));

        return keyAsync.when(
          loading: () => const Scaffold(child: NyLoadingView()),
          error: (err, _) => Scaffold(
            headers: const [NyHeaderBar(title: 'Review Paper', showBack: true)],
            child: ErrorStateView(message: err.toString()),
          ),
          data: (answerKey) {
            if (!_ctrl.initialized &&
                ((!studentsAsync.hasValue && studentsAsync.isLoading) ||
                    (!subsAsync.hasValue && subsAsync.isLoading))) {
              return const Scaffold(child: NyLoadingView());
            }
            if (!_ctrl.initialized && studentsAsync.hasError) {
              return Scaffold(
                headers: const [
                  NyHeaderBar(title: 'Review Paper', showBack: true),
                ],
                child: ErrorStateView(message: studentsAsync.error.toString()),
              );
            }
            if (!_ctrl.initialized && subsAsync.hasError) {
              return Scaffold(
                headers: const [
                  NyHeaderBar(title: 'Review Paper', showBack: true),
                ],
                child: ErrorStateView(message: subsAsync.error.toString()),
              );
            }

            if (!_ctrl.initialized && _ctrl.initError == null && !_initScheduled) {
              _initScheduled = true;
              final studentsSnapshot = studentsAsync.value ?? const <Student>[];
              final subsSnapshot =
                  subsAsync.value ?? const <SubmissionWithResponses>[];
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                unawaited(
                  _initSession(
                    exam: exam,
                    answerKey: answerKey,
                    students: studentsSnapshot,
                    existingSubs: subsSnapshot,
                  ),
                );
              });
            }

            return ListenableBuilder(
              listenable: _ctrl,
              builder: (context, _) {
                if (_ctrl.initError != null) {
                  return Scaffold(
                    headers: const [
                      NyHeaderBar(title: 'Review Paper', showBack: true),
                    ],
                    child: ErrorStateView(message: _ctrl.initError!),
                  );
                }

                if (!_ctrl.initialized) {
                  return const Scaffold(child: NyLoadingView());
                }

                final outcome = _ctrl.outcomeFor(
                  exam: exam,
                  answerKey: answerKey,
                );
                final keyByQ = {for (final k in answerKey) k.questionNumber: k};
                final detectedByQ = {
                  if (_ctrl.scanResult != null)
                    for (final d in _ctrl.scanResult!.items)
                      d.questionNumber: d,
                };
                final visibleResponses = _ctrl.visibleResponses(outcome);
                final activeChoices = AnswerChoice.forCount(exam.choiceCount);
                final students = studentsAsync.value ?? const <Student>[];
                final existingSubs =
                    subsAsync.value ?? const <SubmissionWithResponses>[];
                final gradedStudentIds = existingSubs
                    .map((s) => s.submission.studentId)
                    .whereType<String>()
                    .toSet();

                return Scaffold(
                  headers: [
                    NyHeaderBar(
                      title: _ctrl.sessionQueue != null && _ctrl.queueTotal > 1
                          ? 'Review Paper ${_ctrl.queueIndex + 1} of ${_ctrl.queueTotal}'
                          : 'Review Graded Paper',
                      subtitle:
                          '${exam.title} • ${(_ctrl.draftScanMode ?? exam.sheetMode).displayName}',
                      showBack: true,
                    ),
                  ],
                  footers: [
                    ReviewFooterBar(
                      saving: _saving,
                      isEditingExisting: widget.submissionId != null,
                      hasMoreInQueue: _ctrl.hasMoreInQueue,
                      nextQueueIndex: _ctrl.queueIndex + 2,
                      queueTotal: _ctrl.queueTotal,
                      onSaveAndFinish: () => _save(
                        exam: exam,
                        outcome: outcome,
                        scanNextCamera: false,
                        advanceQueue: false,
                      ),
                      onSavePrimary: () => _save(
                        exam: exam,
                        outcome: outcome,
                        scanNextCamera:
                            widget.submissionId == null && !_ctrl.hasMoreInQueue,
                        advanceQueue: _ctrl.hasMoreInQueue,
                      ),
                    ),
                  ],
                  child: Column(
                    children: [
                      if (_ctrl.imagePath != null && _ctrl.imageFileExists)
                        SheetPreviewHeader(
                          imagePath: _ctrl.imagePath!,
                          decodedImage: _ctrl.decodedSheetImage,
                          scanResult: _ctrl.scanResult,
                          responses: outcome.responses,
                          keyByQ: keyByQ,
                          showOverlayMarkers: _ctrl.showOverlayMarkers,
                          onToggleOverlayMarkers: _ctrl.toggleOverlayMarkers,
                        ),
                      ReviewScoreSummaryBar(
                        exam: exam,
                        outcome: outcome,
                        assignedDisplayName: _ctrl.assignedDisplayName,
                        filter: _ctrl.filter,
                        onPickStudent: () => _openStudentPickerSheet(
                          exam: exam,
                          students: students,
                          gradedStudentIds: gradedStudentIds,
                        ),
                        onQuickAddStudent: () => _quickAddStudent(exam.classId),
                        onFilterChanged: _ctrl.setFilter,
                      ),
                      const Divider(),
                      Expanded(
                        child: visibleResponses.isEmpty
                            ? Center(
                                child: Text(
                                  'No items match this filter.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: cs.mutedForeground,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  10,
                                  14,
                                  24,
                                ),
                                itemCount: visibleResponses.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (_, idx) {
                                  final resp = visibleResponses[idx];
                                  return GradedResponseCard(
                                    response: resp,
                                    answerKeyItem: keyByQ[resp.questionNumber],
                                    detectedItem:
                                        detectedByQ[resp.questionNumber],
                                    decodedSheetImage: _ctrl.decodedSheetImage,
                                    activeChoices: activeChoices,
                                    onOverrideChoice: (choice) =>
                                        _ctrl.overrideChoice(
                                          resp.questionNumber,
                                          choice,
                                        ),
                                    onToggleErasure: (hasErasure) =>
                                        _ctrl.toggleErasure(
                                          resp.questionNumber,
                                          hasErasure,
                                        ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _openStudentPickerSheet({
    required Exam exam,
    required List<Student> students,
    required Set<String> gradedStudentIds,
  }) async {
    final result =
        await openNyBottomSheet<
          ({Student? student, String? manualName, bool quickAdd})
        >(
          context: context,
          builder: (_) => StudentPickerSheet(
            students: students,
            selectedStudent: _ctrl.selectedStudent,
            gradedStudentIds: gradedStudentIds,
            initialManualName: _ctrl.manualName,
          ),
        );
    if (!mounted || result == null) return;
    if (result.quickAdd) {
      await _quickAddStudent(exam.classId);
    } else if (result.student != null) {
      _ctrl.selectStudent(result.student!);
    } else if (result.manualName != null) {
      _ctrl.setManualName(result.manualName!);
    }
  }

  Future<void> _quickAddStudent(String classId) async {
    final commands = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(classCommandsProvider);
    final result = await showNyDialog<({String fullName, String studentCode})>(
      context: context,
      builder: (_) => const StudentFormDialog(
        title: 'Add Student to Roster',
        namePlaceholder: 'e.g. Santos, Maria',
        emptyNameError: 'Name is required',
        confirmLabel: 'Add',
      ),
    );
    if (result == null) return;

    final created = await commands.upsertStudent(
      classId: classId,
      fullName: result.fullName,
      studentCode: result.studentCode,
    );
    if (!mounted) return;
    _ctrl.selectStudent(created);
  }

  Future<void> _save({
    required Exam exam,
    required GradingOutcome outcome,
    required bool scanNextCamera,
    required bool advanceQueue,
  }) async {
    final studentName = _ctrl.assignedDisplayName ?? '';
    if (studentName.isEmpty) {
      showNyToast(
        context,
        'Please select a student or enter a student name.',
        isDestructive: true,
      );
      return;
    }

    final container = ProviderScope.containerOf(context, listen: false);
    final commands = container.read(submissionCommandsProvider);
    setState(() => _saving = true);
    try {
      String? replaceId;
      final selectedStudent = _ctrl.selectedStudent;
      if (selectedStudent != null) {
        final dup = await commands.findExistingForStudent(
          examId: exam.id,
          studentId: selectedStudent.id,
          excludeSubmissionId: _ctrl.activeSubmissionId,
        );
        if (dup != null) {
          if (!mounted) return;
          final replace = await showConfirmDialog(
            context: context,
            title: 'Replace existing grade?',
            message:
                '${selectedStudent.fullName} already has a saved score (${dup.percentage.toStringAsFixed(1)}%) for this exam. Replace it with this scan?',
            confirmLabel: 'Replace',
          );
          if (!replace) {
            if (mounted) setState(() => _saving = false);
            return;
          }
          replaceId = dup.id;
        }
      }

      final now = DateTime.now();
      final sub = Submission(
        id: _ctrl.activeSubmissionId ?? _uuid.v4(),
        examId: exam.id,
        studentId: selectedStudent?.id,
        studentNameSnapshot: studentName,
        scanMode: _ctrl.draftScanMode ?? exam.sheetMode,
        imagePath: _ctrl.imagePath,
        earnedPoints: outcome.earnedPoints,
        maxPoints: outcome.maxPoints,
        percentage: outcome.percentage,
        passed: outcome.passed,
        flaggedCount: outcome.flaggedCount,
        erasureCount: outcome.erasureCount,
        gradedAt: now,
        updatedAt: now,
      );

      await commands.saveSubmission(
        exam: exam,
        submission: sub,
        responses: outcome.responses,
        replaceSubmissionId: replaceId,
      );

      if (!mounted) return;
      showNyToast(
        context,
        'Saved $studentName (${outcome.percentage.toStringAsFixed(1)}%)',
      );
      if (advanceQueue && _ctrl.hasMoreInQueue) {
        final key = await container.read(examAnswerKeyProvider(exam.id).future);
        final students = await container.read(
          classStudentsProvider(exam.classId).future,
        );
        final subs = await container.read(
          examSubmissionsProvider(exam.id).future,
        );
        if (!mounted) return;
        _ctrl.loadDraft(
          exam: exam,
          answerKey: key,
          students: students,
          existingSubs: subs,
          index: _ctrl.queueIndex + 1,
        );
        unawaited(_ctrl.refreshImageAssets());
      } else if (scanNextCamera) {
        context.pushReplacement(AppRoutes.scan(exam.id));
      } else {
        context.pop();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
