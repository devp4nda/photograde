import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/entities.dart';
import '../../../../core/models/enums.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/status_views.dart';

/// Resume card on the Classes home screen pointing to the most recent exam.
class ActiveExamResumeCard extends StatelessWidget {
  const ActiveExamResumeCard({super.key, required this.resume});

  final ActiveExamResume resume;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final exam = resume.exam;
    final totalTarget = resume.studentCount > 0 ? resume.studentCount : null;
    final progressRatio = totalTarget != null && totalTarget > 0
        ? (resume.submissionCount / totalTarget).clamp(0.0, 1.0)
        : (resume.submissionCount > 0 ? 1.0 : 0.0);
    final remaining = totalTarget != null
        ? (totalTarget - resume.submissionCount).clamp(0, 9999)
        : null;
    final sheetBadge = exam.sheetMode == SheetMode.borderedColumns
        ? '${exam.sheetColumns}×${exam.rowsPerColumn} ${exam.choiceRangeLabel}'
        : exam.sheetMode.displayName;

    return NyCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const NyPill(label: 'CONTINUE GRADING', mono: true),
                        Text(
                          sheetBadge,
                          style: Theme.of(context).typography.mono.copyWith(
                            fontSize: 11,
                            color: cs.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      exam.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: cs.foreground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${resume.className} • ${exam.erasurePolicyLabel}',
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                totalTarget != null
                    ? '${resume.submissionCount}/$totalTarget'
                    : '${resume.submissionCount} graded',
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: cs.foreground,
                  ),
                ),
              ),
            ],
          ),
          if (totalTarget != null) ...[
            const SizedBox(height: 12),
            NyProgressBar(value: progressRatio, height: 6),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${(progressRatio * 100).round()}% graded',
                  style: AppTheme.tabular(
                    TextStyle(fontSize: 11, color: cs.mutedForeground),
                  ),
                ),
                Text(
                  remaining == 0
                      ? 'All roster graded'
                      : '$remaining paper${remaining == 1 ? '' : 's'} left',
                  style: AppTheme.tabular(
                    TextStyle(fontSize: 11, color: cs.mutedForeground),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  size: ButtonSize.small,
                  onPressed: () => context.push(AppRoutes.scan(exam.id)),
                  leading: const Icon(LucideIcons.camera, size: 15),
                  child: const Text('Resume Scan'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlineButton(
                  size: ButtonSize.small,
                  onPressed: () =>
                      context.push(AppRoutes.examDashboard(exam.id)),
                  leading: const Icon(LucideIcons.chartColumn, size: 15),
                  child: const Text('Analytics'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
