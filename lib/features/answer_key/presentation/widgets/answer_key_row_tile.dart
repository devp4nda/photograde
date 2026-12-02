import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/score_format.dart';
import '../../../../core/widgets/status_views.dart';
import 'points_input_dialog.dart';

/// Single row in the answer key table with question number, choices, and weight.
class AnswerKeyRowTile extends StatelessWidget {
  const AnswerKeyRowTile({
    super.key,
    required this.row,
    required this.activeChoices,
    required this.onChoiceChanged,
    required this.onEditPoints,
  });

  final EditableKeyRow row;
  final List<AnswerChoice> activeChoices;
  final ValueChanged<AnswerChoice> onChoiceChanged;
  final VoidCallback onEditPoints;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            child: Text(
              '${row.questionNumber}.',
              style: AppTheme.tabular(
                TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: cs.mutedForeground,
                ),
              ),
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 5,
              runSpacing: 4,
              children: [
                for (final choice in activeChoices)
                  NyTogglePill(
                    label: choice.label,
                    selected: row.choice == choice,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    onTap: () => onChoiceChanged(choice),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'Edit weight for item ${row.questionNumber}',
            child: Clickable(
              onPressed: onEditPoints,
              mouseCursor: const WidgetStatePropertyAll(
                SystemMouseCursors.click,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: row.points != 1
                      ? cs.primary.withValues(alpha: 0.1)
                      : cs.muted,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: cs.border),
                ),
                child: Text(
                  '${formatPoints(row.points)} pt',
                  style: AppTheme.tabular(
                    TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: cs.foreground,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
