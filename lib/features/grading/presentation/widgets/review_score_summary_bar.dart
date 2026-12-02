import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/entities.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/score_format.dart';
import '../../../../core/widgets/status_views.dart';
import '../../application/submission_review_controller.dart';
import '../../scoring_engine.dart';

/// Score headline, erasure/review badges, student picker row, and response filter rail.
class ReviewScoreSummaryBar extends StatelessWidget {
  const ReviewScoreSummaryBar({
    super.key,
    required this.exam,
    required this.outcome,
    required this.assignedDisplayName,
    required this.filter,
    required this.onPickStudent,
    required this.onQuickAddStudent,
    required this.onFilterChanged,
  });

  final Exam exam;
  final GradingOutcome outcome;
  final String? assignedDisplayName;
  final ReviewFilter filter;
  final VoidCallback onPickStudent;
  final VoidCallback onQuickAddStudent;
  final ValueChanged<ReviewFilter> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final overErasureLimit =
        exam.maxAllowedErasures != null &&
        outcome.erasureCount > exam.maxAllowedErasures!;
    final erasureSummary = exam.maxAllowedErasures == null
        ? 'Erasures: ${outcome.erasureCount} (unlimited)'
        : 'Erasures: ${outcome.erasureCount}/${exam.maxAllowedErasures}';

    return Container(
      color: cs.background,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${formatPoints(outcome.earnedPoints)} / ${formatPoints(outcome.maxPoints)}  (${outcome.percentage.toStringAsFixed(1)}%)',
                  style: AppTheme.tabular(
                    TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: cs.foreground,
                    ),
                  ),
                ),
              ),
              if (outcome.passed)
                StatusBadge.success(
                  context,
                  icon: LucideIcons.check,
                  label: 'PASS',
                )
              else
                StatusBadge.danger(
                  context,
                  icon: LucideIcons.x,
                  label: 'FAIL',
                ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 5,
            children: [
              if (overErasureLimit)
                StatusBadge.danger(
                  context,
                  icon: LucideIcons.triangleAlert,
                  label: erasureSummary,
                )
              else if (outcome.erasureCount > 0)
                StatusBadge.warning(
                  context,
                  icon: LucideIcons.triangleAlert,
                  label: erasureSummary,
                )
              else
                StatusBadge.neutral(
                  context,
                  icon: LucideIcons.triangleAlert,
                  label: erasureSummary,
                ),
              if (outcome.flaggedCount > 0)
                StatusBadge.warning(
                  context,
                  icon: LucideIcons.triangleAlert,
                  label: '${outcome.flaggedCount} Needs Review',
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: NySelectTrigger(
                  leadingIcon: LucideIcons.users,
                  label:
                      assignedDisplayName ??
                      'Assign student from roster or type name...',
                  isPlaceholder: assignedDisplayName == null,
                  borderColor: assignedDisplayName == null
                      ? AppTheme.warningBorder(context)
                      : cs.border,
                  onTap: onPickStudent,
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                tooltip: const TooltipContainer(
                  child: Text('Add student to roster'),
                ).call,
                child: IconButton.outline(
                  size: ButtonSize.small,
                  onPressed: onQuickAddStudent,
                  icon: const Icon(LucideIcons.userPlus, size: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          NySegmentedBar<ReviewFilter>(
            value: filter,
            scrollable: true,
            onChanged: onFilterChanged,
            items: [
              (
                value: ReviewFilter.all,
                label: 'All (${outcome.responses.length})',
                icon: null,
              ),
              (
                value: ReviewFilter.flagged,
                label: 'Flagged (${outcome.flaggedCount})',
                icon: null,
              ),
              (
                value: ReviewFilter.erasures,
                label: 'Erasures (${outcome.erasureCount})',
                icon: null,
              ),
              const (
                value: ReviewFilter.incorrect,
                label: 'Wrong',
                icon: null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
