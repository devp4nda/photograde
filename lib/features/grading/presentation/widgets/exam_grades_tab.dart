import 'package:intl/intl.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/entities.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/score_format.dart';
import '../../../../core/widgets/status_views.dart';

enum _GradeSortMode { nameAsc, scoreDesc }

/// Searchable, sortable list of graded student papers inside [ExamDashboardScreen].
class ExamGradesTab extends StatefulWidget {
  const ExamGradesTab({
    super.key,
    required this.exam,
    required this.submissions,
    required this.onScanPressed,
    required this.onOpenReview,
    required this.onDeleteSubmission,
  });

  final Exam exam;
  final List<SubmissionWithResponses> submissions;
  final VoidCallback onScanPressed;
  final ValueChanged<String> onOpenReview;
  final ValueChanged<SubmissionWithResponses> onDeleteSubmission;

  @override
  State<ExamGradesTab> createState() => _ExamGradesTabState();
}

class _ExamGradesTabState extends State<ExamGradesTab> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  _GradeSortMode _sortMode = _GradeSortMode.nameAsc;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (widget.submissions.isEmpty) {
      return EmptyStateView(
        icon: LucideIcons.scanLine,
        title: 'No graded papers yet',
        message:
            'Tap "Scan Papers" above to grade answer sheets using your camera or saved gallery photos.',
        actionLabel: 'Scan First Paper',
        onAction: widget.onScanPressed,
      );
    }

    final q = _query.toLowerCase();
    final filtered = q.isEmpty
        ? [...widget.submissions]
        : widget.submissions
              .where(
                (s) =>
                    s.submission.studentNameSnapshot.toLowerCase().contains(
                      q,
                    ) ||
                    s.studentCode.toLowerCase().contains(q),
              )
              .toList();

    if (_sortMode == _GradeSortMode.nameAsc) {
      filtered.sort(
        (a, b) => a.submission.studentNameSnapshot.toLowerCase().compareTo(
          b.submission.studentNameSnapshot.toLowerCase(),
        ),
      );
    } else {
      filtered.sort(
        (a, b) => b.submission.percentage.compareTo(a.submission.percentage),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: NySearchField(
                  controller: _searchCtrl,
                  placeholder: 'Search graded students...',
                  onChanged: (v) => setState(() => _query = v.trim()),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 122,
                child: NySegmentedBar<_GradeSortMode>(
                  value: _sortMode,
                  onChanged: (m) => setState(() => _sortMode = m),
                  items: const [
                    (value: _GradeSortMode.nameAsc, label: 'Name', icon: null),
                    (
                      value: _GradeSortMode.scoreDesc,
                      label: 'Score',
                      icon: null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'No graded papers match "$_query".',
                    style: TextStyle(fontSize: 13, color: cs.mutedForeground),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final item = filtered[idx];
                    final sub = item.submission;
                    return NyCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      onTap: () => widget.onOpenReview(sub.id),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sub.studentNameSnapshot,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: cs.foreground,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${formatPoints(sub.earnedPoints)}/${formatPoints(sub.maxPoints)} pts • '
                                  '${sub.erasureCount} erasure${sub.erasureCount == 1 ? '' : 's'} • '
                                  '${DateFormat('MMM d, h:mm a').format(sub.gradedAt)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.tabular(
                                    TextStyle(
                                      fontSize: 11.5,
                                      color: cs.mutedForeground,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (sub.passed)
                            StatusBadge.success(
                              context,
                              icon: LucideIcons.check,
                              label: '${sub.percentage.toStringAsFixed(1)}%',
                            )
                          else
                            StatusBadge.danger(
                              context,
                              icon: LucideIcons.x,
                              label: '${sub.percentage.toStringAsFixed(1)}%',
                            ),
                          const SizedBox(width: 4),
                          Tooltip(
                            tooltip: const TooltipContainer(
                              child: Text('Delete grade'),
                            ).call,
                            child: IconButton.ghost(
                              size: ButtonSize.small,
                              onPressed: () => widget.onDeleteSubmission(item),
                              icon: Icon(
                                LucideIcons.trash2,
                                size: 15,
                                color: cs.mutedForeground,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
