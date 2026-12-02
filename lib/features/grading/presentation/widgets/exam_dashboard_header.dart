import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/entities.dart';
import '../../../../core/models/enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/status_views.dart';
import '../../scoring_engine.dart';

/// Top-level tabs on [ExamDashboardScreen].
enum DashboardTab { grades, analysis }

/// Compact KPI stat card (wrap in [Expanded] inside horizontal rows).
class KpiTile extends StatelessWidget {
  const KpiTile({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cs.border),
        boxShadow: AppTheme.cardShadow(context),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppTheme.tabular(
              TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: valueColor ?? cs.foreground,
              ),
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: cs.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

/// Action bar, KPI summary row, and tab rail for [ExamDashboardScreen].
class ExamDashboardHeader extends StatelessWidget {
  const ExamDashboardHeader({
    super.key,
    required this.exam,
    required this.answerKeyCount,
    required this.submissionCount,
    required this.analytics,
    required this.tab,
    required this.onTabChanged,
    required this.onScanPapers,
    required this.onEditKey,
    required this.onCalibrateOrTemplates,
    required this.onExport,
  });

  final Exam exam;
  final int answerKeyCount;
  final int submissionCount;
  final ExamAnalytics analytics;
  final DashboardTab tab;
  final ValueChanged<DashboardTab> onTabChanged;
  final VoidCallback onScanPapers;
  final VoidCallback onEditKey;
  final VoidCallback onCalibrateOrTemplates;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasKey = answerKeyCount > 0;
    final hasSubs = submissionCount > 0;

    return Container(
      width: double.infinity,
      color: cs.background,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  size: ButtonSize.small,
                  onPressed: hasKey ? onScanPapers : null,
                  leading: const Icon(LucideIcons.camera, size: 15),
                  child: const Text('Scan Papers'),
                ),
              ),
              const SizedBox(width: 8),
              OutlineButton(
                size: ButtonSize.small,
                onPressed: onEditKey,
                leading: const Icon(LucideIcons.keyRound, size: 14),
                child: Text(
                  hasKey ? 'Key ($answerKeyCount)' : 'Set Key',
                ),
              ),
              const SizedBox(width: 6),
              if (exam.sheetMode == SheetMode.calibratedGrid)
                Tooltip(
                  tooltip: const TooltipContainer(
                    child: Text('Calibrate grid'),
                  ).call,
                  child: IconButton.outline(
                    size: ButtonSize.small,
                    onPressed: onCalibrateOrTemplates,
                    icon: const Icon(LucideIcons.grid3x3, size: 15),
                  ),
                )
              else
                Tooltip(
                  tooltip: const TooltipContainer(
                    child: Text('Print OMR template'),
                  ).call,
                  child: IconButton.outline(
                    size: ButtonSize.small,
                    onPressed: onCalibrateOrTemplates,
                    icon: const Icon(LucideIcons.printer, size: 15),
                  ),
                ),
              const SizedBox(width: 6),
              Tooltip(
                tooltip: const TooltipContainer(
                  child: Text('Export grades'),
                ).call,
                child: IconButton.outline(
                  size: ButtonSize.small,
                  onPressed: hasSubs ? onExport : null,
                  icon: const Icon(LucideIcons.download, size: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: KpiTile(
                  label: 'Graded',
                  value: '${analytics.gradedCount}',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: KpiTile(
                  label: 'Mean',
                  value: '${analytics.averagePercent.toStringAsFixed(1)}%',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: KpiTile(
                  label: 'Pass Rate',
                  value: '${analytics.passRatePercent.toStringAsFixed(0)}%',
                  valueColor: analytics.gradedCount > 0
                      ? (analytics.passRatePercent >= 75
                            ? AppTheme.success(context)
                            : AppTheme.warning(context))
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          NySegmentedBar<DashboardTab>(
            value: tab,
            onChanged: onTabChanged,
            items: [
              (
                value: DashboardTab.grades,
                label: 'Grades ($submissionCount)',
                icon: LucideIcons.users,
              ),
              const (
                value: DashboardTab.analysis,
                label: 'Item Analysis',
                icon: LucideIcons.chartColumn,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
