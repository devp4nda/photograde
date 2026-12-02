import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/entities.dart';
import '../../../../core/models/enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/status_views.dart';
import '../../scoring_engine.dart';
import 'score_distribution_chart_card.dart';

/// Item analysis tab showing score distribution, most-missed items, and distractors.
class ExamItemAnalysisTab extends StatelessWidget {
  const ExamItemAnalysisTab({
    super.key,
    required this.exam,
    required this.analytics,
  });

  final Exam exam;
  final ExamAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    if (analytics.itemStats.isEmpty) {
      return const EmptyStateView(
        icon: LucideIcons.chartColumn,
        title: 'No answer key yet',
        message:
            'Save an answer key to see score charts, most-missed questions, and choice distributions.',
      );
    }

    final activeChoices = AnswerChoice.forCount(exam.choiceCount);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        if (analytics.gradedCount > 0) ...[
          ScoreDistributionChartCard(buckets: analytics.scoreDistribution),
          const SizedBox(height: 10),
          NyCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NySectionHeader(label: 'Top Most-Missed Questions'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final missed in analytics.mostMissedItems.take(6))
                      missed.correctPercent < 60
                          ? StatusBadge.danger(
                              context,
                              icon: LucideIcons.trendingDown,
                              label:
                                  'Q${missed.questionNumber}: ${missed.correctPercent.toStringAsFixed(0)}%',
                            )
                          : StatusBadge.warning(
                              context,
                              icon: LucideIcons.trendingDown,
                              label:
                                  'Q${missed.questionNumber}: ${missed.correctPercent.toStringAsFixed(0)}%',
                            ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const NySectionHeader(label: 'Per-Item Distractor Breakdown'),
          const SizedBox(height: 8),
        ],
        for (final stat in analytics.itemStats)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ItemDistractorCard(
              stat: stat,
              activeChoices: activeChoices,
            ),
          ),
      ],
    );
  }
}

/// Per-question accuracy bar and choice breakdown card.
class ItemDistractorCard extends StatelessWidget {
  const ItemDistractorCard({
    super.key,
    required this.stat,
    required this.activeChoices,
  });

  final ItemAnalysisStat stat;
  final List<AnswerChoice> activeChoices;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = stat.correctPercent >= 75
        ? AppTheme.success(context)
        : (stat.correctPercent >= 50
              ? AppTheme.warning(context)
              : AppTheme.danger(context));

    return NyCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Item ${stat.questionNumber}',
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: cs.foreground,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              NyPill(
                icon: LucideIcons.keyRound,
                label: 'Key ${stat.correctChoice.label}',
                mono: true,
              ),
              const Spacer(),
              Text(
                '${stat.correctCount}/${stat.totalSubmissions} (${stat.correctPercent.toStringAsFixed(0)}%)',
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          NyProgressBar(
            value: (stat.correctPercent / 100.0).clamp(0.0, 1.0),
            height: 6,
            color: color,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final c in activeChoices)
                Expanded(
                  child: _MiniChoiceBar(
                    label: c.label,
                    count: stat.choiceCounts[c] ?? 0,
                    total: stat.totalSubmissions,
                    isKey: c == stat.correctChoice,
                  ),
                ),
              Expanded(
                child: _MiniChoiceBar(
                  label: '-',
                  count: stat.blankCount,
                  total: stat.totalSubmissions,
                  isKey: false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniChoiceBar extends StatelessWidget {
  const _MiniChoiceBar({
    required this.label,
    required this.count,
    required this.total,
    required this.isKey,
  });

  final String label;
  final int count;
  final int total;
  final bool isKey;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ratio = total == 0 ? 0.0 : (count / total).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        children: [
          Text(
            '$label:$count',
            style: AppTheme.tabular(
              TextStyle(
                fontSize: 10.5,
                fontWeight: isKey ? FontWeight.w700 : FontWeight.w500,
                color: isKey ? AppTheme.success(context) : cs.mutedForeground,
              ),
            ),
          ),
          const SizedBox(height: 3),
          NyProgressBar(
            value: ratio,
            height: 4,
            color: isKey
                ? AppTheme.success(context)
                : cs.mutedForeground.withValues(alpha: 0.45),
          ),
        ],
      ),
    );
  }
}
