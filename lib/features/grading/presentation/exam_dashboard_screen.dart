import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../core/models/entities.dart';
import '../../../core/models/enums.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_views.dart';
import '../../exams/application/exam_commands.dart';
import '../../exports/presentation/export_sheet.dart';
import '../application/submission_commands.dart';
import '../scoring_engine.dart';
import 'widgets/exam_dashboard_header.dart';
import 'widgets/exam_grades_tab.dart';
import 'widgets/exam_item_analysis_tab.dart';

class ExamDashboardScreen extends ConsumerStatefulWidget {
  const ExamDashboardScreen({super.key, required this.examId});

  final String examId;

  @override
  ConsumerState<ExamDashboardScreen> createState() =>
      _ExamDashboardScreenState();
}

class _ExamDashboardScreenState extends ConsumerState<ExamDashboardScreen> {
  DashboardTab _tab = DashboardTab.grades;

  @override
  Widget build(BuildContext context) {
    final examAsync = ref.watch(examDetailProvider(widget.examId));
    final keyAsync = ref.watch(examAnswerKeyProvider(widget.examId));
    final subsAsync = ref.watch(examSubmissionsProvider(widget.examId));

    return NyAsyncScaffold<Exam>(
      value: examAsync,
      title: 'Exam',
      notFoundMessage: 'Exam not found.',
      onRetry: () => ref.invalidate(examDetailProvider(widget.examId)),
      builder: (exam) {
        if ((!subsAsync.hasValue && subsAsync.isLoading) ||
            (!keyAsync.hasValue && keyAsync.isLoading)) {
          return Scaffold(
            headers: [NyHeaderBar(title: exam.title, showBack: true)],
            child: const NyLoadingView(),
          );
        }
        if (subsAsync.hasError) {
          return Scaffold(
            headers: [NyHeaderBar(title: exam.title, showBack: true)],
            child: ErrorStateView(
              message: subsAsync.error.toString(),
              onRetry: () =>
                  ref.invalidate(examSubmissionsProvider(widget.examId)),
            ),
          );
        }
        if (keyAsync.hasError) {
          return Scaffold(
            headers: [NyHeaderBar(title: exam.title, showBack: true)],
            child: ErrorStateView(
              message: keyAsync.error.toString(),
              onRetry: () =>
                  ref.invalidate(examAnswerKeyProvider(widget.examId)),
            ),
          );
        }

        final classAsync = ref.watch(classDetailProvider(exam.classId));
        final answerKey = keyAsync.value ?? const <AnswerKeyItem>[];
        final submissions =
            subsAsync.value ?? const <SubmissionWithResponses>[];
        final analytics =
            ref.watch(examAnalyticsProvider(widget.examId)) ??
            ScoringEngine.computeAnalytics(
              answerKey: answerKey,
              submissions: submissions,
              choiceCount: exam.choiceCount,
            );

        return Scaffold(
          headers: [
            NyHeaderBar(
              title: exam.title,
              subtitle:
                  '${exam.sheetMode.displayName} • ${exam.erasurePolicyLabel}',
              showBack: true,
              trailing: [
                Tooltip(
                  tooltip: const TooltipContainer(
                    child: Text('Edit exam settings'),
                  ).call,
                  child: IconButton.outline(
                    size: ButtonSize.small,
                    onPressed: () => context.push(
                      AppRoutes.examEdit(exam.classId, exam.id),
                    ),
                    icon: const Icon(LucideIcons.pencil, size: 15),
                  ),
                ),
                Tooltip(
                  tooltip: const TooltipContainer(
                    child: Text('Delete exam'),
                  ).call,
                  child: IconButton.outline(
                    size: ButtonSize.small,
                    onPressed: () => _deleteExam(exam),
                    icon: Icon(
                      LucideIcons.trash2,
                      size: 15,
                      color: AppTheme.danger(context),
                    ),
                  ),
                ),
              ],
            ),
          ],
          child: Column(
            children: [
              ExamDashboardHeader(
                exam: exam,
                answerKeyCount: answerKey.length,
                submissionCount: submissions.length,
                analytics: analytics,
                tab: _tab,
                onTabChanged: (next) => setState(() => _tab = next),
                onScanPapers: () => context.push(AppRoutes.scan(exam.id)),
                onEditKey: () => context.push(AppRoutes.answerKey(exam.id)),
                onCalibrateOrTemplates: () {
                  if (exam.sheetMode == SheetMode.calibratedGrid) {
                    context.push(AppRoutes.calibrate(exam.id));
                  } else {
                    context.push(AppRoutes.templates(examId: exam.id));
                  }
                },
                onExport: () => _openExportSheet(
                  schoolClass: classAsync.value,
                  exam: exam,
                  answerKey: answerKey,
                  submissions: submissions,
                ),
              ),
              const Divider(),
              Expanded(
                child: _tab == DashboardTab.grades
                    ? ExamGradesTab(
                        exam: exam,
                        submissions: submissions,
                        onScanPressed: () =>
                            context.push(AppRoutes.scan(exam.id)),
                        onOpenReview: (submissionId) => context.push(
                          AppRoutes.review(exam.id, submissionId: submissionId),
                        ),
                        onDeleteSubmission: (item) =>
                            _deleteSubmissionWithUndo(exam, item),
                      )
                    : ExamItemAnalysisTab(exam: exam, analytics: analytics),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openExportSheet({
    required SchoolClass? schoolClass,
    required Exam exam,
    required List<AnswerKeyItem> answerKey,
    required List<SubmissionWithResponses> submissions,
  }) async {
    final container = ProviderScope.containerOf(context, listen: false);
    var resolvedClass = schoolClass;
    if (resolvedClass == null) {
      try {
        resolvedClass = await container.read(
          classDetailProvider(exam.classId).future,
        );
      } on Object catch (_) {
        resolvedClass = null;
      }
    }
    if (!mounted) return;
    if (resolvedClass == null) {
      showNyToast(
        context,
        'Could not load class details for export.',
        isDestructive: true,
      );
      return;
    }

    await openNyBottomSheet<void>(
      context: context,
      builder: (_) => ExportGradebookSheet(
        schoolClass: resolvedClass!,
        exam: exam,
        answerKey: answerKey,
        submissions: submissions,
      ),
    );
  }

  Future<void> _deleteSubmissionWithUndo(
    Exam exam,
    SubmissionWithResponses item,
  ) async {
    final commands = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(submissionCommandsProvider);
    await commands.deleteSubmission(
      exam: exam,
      submissionId: item.submission.id,
    );

    if (!mounted) return;
    showNyToast(
      context,
      'Removed grade for ${item.submission.studentNameSnapshot}',
      actionLabel: 'UNDO',
      onAction: () async {
        await commands.restoreSubmission(
          exam: exam,
          submission: item.submission,
          responses: item.responses,
        );
      },
    );
  }

  Future<void> _deleteExam(Exam exam) async {
    final commands = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(examCommandsProvider);
    final ok = await showConfirmDialog(
      context: context,
      title: 'Delete "${exam.title}"?',
      message:
          'This removes the answer key and all graded student submissions for this exam.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok) return;
    await commands.deleteExam(classId: exam.classId, examId: exam.id);
    if (mounted) {
      showNyToast(context, 'Deleted "${exam.title}"');
      context.pop();
    }
  }
}
