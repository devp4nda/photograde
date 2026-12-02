import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../theme/app_theme.dart';

/// Accessible New York status badge pairing icon + text + color.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.borderColor,
  });

  static StatusBadge success(
    BuildContext context, {
    Key? key,
    required IconData icon,
    required String label,
  }) {
    return StatusBadge(
      key: key,
      icon: icon,
      label: label,
      color: AppTheme.success(context),
      backgroundColor: AppTheme.successSoft(context),
      borderColor: AppTheme.successBorder(context),
    );
  }

  static StatusBadge warning(
    BuildContext context, {
    Key? key,
    required IconData icon,
    required String label,
  }) {
    return StatusBadge(
      key: key,
      icon: icon,
      label: label,
      color: AppTheme.warning(context),
      backgroundColor: AppTheme.warningSoft(context),
      borderColor: AppTheme.warningBorder(context),
    );
  }

  static StatusBadge danger(
    BuildContext context, {
    Key? key,
    required IconData icon,
    required String label,
  }) {
    return StatusBadge(
      key: key,
      icon: icon,
      label: label,
      color: AppTheme.danger(context),
      backgroundColor: AppTheme.dangerSoft(context),
      borderColor: AppTheme.dangerBorder(context),
    );
  }

  static StatusBadge neutral(
    BuildContext context, {
    Key? key,
    required IconData icon,
    required String label,
  }) {
    final cs = Theme.of(context).colorScheme;
    return StatusBadge(
      key: key,
      icon: icon,
      label: label,
      color: cs.mutedForeground,
      backgroundColor: cs.muted,
      borderColor: cs.border,
    );
  }

  final IconData icon;
  final String label;
  final Color color;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor ?? color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor ?? color.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.tabular(
                TextStyle(
                  color: color,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact monochrome New York pill badge for neutral metadata.
class NyPill extends StatelessWidget {
  const NyPill({
    super.key,
    required this.label,
    this.icon,
    this.outlined = false,
    this.mono = false,
  });

  final String label;
  final IconData? icon;
  final bool outlined;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final typography = Theme.of(context).typography;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7.5, vertical: 2.5),
      decoration: BoxDecoration(
        color: outlined ? Colors.transparent : cs.muted,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: outlined ? cs.border : Colors.transparent),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: cs.mutedForeground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTheme.tabular(
              (mono ? typography.mono : const TextStyle()).copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: outlined ? cs.mutedForeground : cs.foreground,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Accessible choice/toggle pill used in Answer Key Editor and Submission Review.
class NyTogglePill extends StatelessWidget {
  const NyTogglePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.wide = false,
    this.isWarning = false,
    this.minWidth,
    this.fontSize = 12,
    this.fontWeight = FontWeight.w600,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool wide;
  final bool isWarning;
  final double? minWidth;
  final double fontSize;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = selected
        ? (isWarning ? AppTheme.warningSoft(context) : cs.primary)
        : cs.background;
    final border = selected
        ? (isWarning ? AppTheme.warning(context) : cs.primary)
        : cs.border;
    final fg = selected
        ? (isWarning ? AppTheme.warning(context) : cs.primaryForeground)
        : cs.foreground;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Clickable(
        onPressed: onTap,
        mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          height: 30,
          constraints: BoxConstraints(minWidth: minWidth ?? (wide ? 56 : 34)),
          padding: EdgeInsets.symmetric(horizontal: wide ? 10 : 0),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: fontWeight,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}
