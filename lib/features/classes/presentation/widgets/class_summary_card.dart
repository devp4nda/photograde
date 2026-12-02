import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/entities.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/status_views.dart';

/// Card summarizing a class/section with student count, exam count, and mean %.
class ClassSummaryCard extends StatelessWidget {
  const ClassSummaryCard({
    super.key,
    required this.summary,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final ClassSummary summary;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String _initials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'C';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      final last = parts.last;
      if (last.length <= 3) return last.toUpperCase();
      return '${parts.first[0]}${last[0]}'.toUpperCase();
    }
    return trimmed.substring(0, trimmed.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = summary.schoolClass;
    final meta = [
      if (c.subject.isNotEmpty) c.subject,
      if (c.schoolYear.isNotEmpty) c.schoolYear,
    ].join(' • ');

    return NyCard(
      padding: const EdgeInsets.all(13),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: cs.muted,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: cs.border),
            ),
            alignment: Alignment.center,
            child: Text(
              _initials(c.name),
              style: Theme.of(context).typography.mono.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: cs.foreground,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: cs.foreground,
                        ),
                      ),
                    ),
                    if (summary.averagePercent != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        'Avg ${summary.averagePercent!.toStringAsFixed(1)}%',
                        style: AppTheme.tabular(
                          TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.success(context),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.mutedForeground,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    NyPill(
                      icon: LucideIcons.users,
                      label:
                          '${summary.studentCount} ${summary.studentCount == 1 ? 'student' : 'students'}',
                    ),
                    NyPill(
                      outlined: true,
                      label:
                          '${summary.examCount} ${summary.examCount == 1 ? 'exam' : 'exams'}',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Tooltip(
            tooltip: const TooltipContainer(
              child: Text('Class actions'),
            ).call,
            child: IconButton.ghost(
              size: ButtonSize.small,
              onPressed: () => _showClassActions(context),
              icon: Icon(
                LucideIcons.ellipsisVertical,
                size: 16,
                color: cs.mutedForeground,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showClassActions(BuildContext context) async {
    final action = await showNyActionSheet<String>(
      context: context,
      title: summary.schoolClass.name,
      options: const [
        NyActionOption(
          value: 'edit',
          label: 'Edit Class Details',
          icon: LucideIcons.pencil,
        ),
        NyActionOption(
          value: 'delete',
          label: 'Delete Class',
          icon: LucideIcons.trash2,
          isDestructive: true,
        ),
      ],
    );
    if (action == 'edit') onEdit();
    if (action == 'delete') onDelete();
  }
}
