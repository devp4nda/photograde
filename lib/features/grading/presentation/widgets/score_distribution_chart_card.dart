import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/status_views.dart';
import '../../scoring_engine.dart';

/// Interactive bar chart card displaying class percentage distribution buckets.
class ScoreDistributionChartCard extends StatefulWidget {
  const ScoreDistributionChartCard({super.key, required this.buckets});

  final List<ScoreBucket> buckets;

  @override
  State<ScoreDistributionChartCard> createState() =>
      _ScoreDistributionChartCardState();
}

class _ScoreDistributionChartCardState
    extends State<ScoreDistributionChartCard> {
  int? _selectedBarIndex;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final buckets = widget.buckets;
    final maxBucket = buckets.map((b) => b.count).fold<int>(1, math.max);
    final selectedBucket =
        _selectedBarIndex != null && _selectedBarIndex! < buckets.length
        ? buckets[_selectedBarIndex!]
        : null;

    return NyCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: NySectionHeader(label: 'Score Distribution'),
              ),
              if (selectedBucket != null)
                NyPill(
                  mono: true,
                  label:
                      '${selectedBucket.label}: ${selectedBucket.count} paper${selectedBucket.count == 1 ? '' : 's'}',
                )
              else
                Text(
                  'Tap a bar to inspect',
                  style: TextStyle(
                    fontSize: 11,
                    color: cs.mutedForeground,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 148,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: (maxBucket + 1).toDouble(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: math.max(
                    1,
                    ((maxBucket + 1) / 3).ceilToDouble(),
                  ),
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: cs.border,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  enabled: true,
                  touchCallback: (event, response) {
                    if (!event.isInterestedForInteractions) return;
                    final idx = response?.spot?.touchedBarGroupIndex;
                    if (idx != null && idx != _selectedBarIndex) {
                      setState(() => _selectedBarIndex = idx);
                    }
                  },
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => cs.foreground,
                    tooltipPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final b = buckets[group.x];
                      return BarTooltipItem(
                        '${b.label}\n${b.count} paper${b.count == 1 ? '' : 's'}',
                        AppTheme.tabular(
                          TextStyle(
                            color: cs.background,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      interval: math.max(
                        1,
                        ((maxBucket + 1) / 3).ceilToDouble(),
                      ),
                      getTitlesWidget: (val, _) {
                        if (val % 1 != 0) return const SizedBox.shrink();
                        return Text(
                          '${val.toInt()}',
                          style: AppTheme.tabular(
                            TextStyle(
                              fontSize: 10,
                              color: cs.mutedForeground,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      getTitlesWidget: (val, _) {
                        final idx = val.toInt();
                        if (idx < 0 || idx >= buckets.length) {
                          return const SizedBox.shrink();
                        }
                        final isSel = idx == _selectedBarIndex;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            buckets[idx].label,
                            style: AppTheme.tabular(
                              TextStyle(
                                fontSize: 10.5,
                                fontWeight: isSel
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSel
                                    ? cs.foreground
                                    : cs.mutedForeground,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < buckets.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: buckets[i].count.toDouble(),
                          width: 22,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(5),
                          ),
                          color: buckets[i].count == 0
                              ? cs.muted
                              : (_selectedBarIndex == i
                                    ? AppTheme.success(context)
                                    : cs.primary),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
