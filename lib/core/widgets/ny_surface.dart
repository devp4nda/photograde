import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../theme/app_theme.dart';

/// Crisp hairline New York card (`8px` radius, `1px` border, subtle shadow-xs).
class NyCard extends StatelessWidget {
  const NyCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
    this.borderColor,
    this.borderWidth = 1,
    this.backgroundColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  final double borderWidth;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final content = Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? cs.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: borderColor ?? cs.border,
          width: borderWidth,
        ),
        boxShadow: AppTheme.cardShadow(context),
      ),
      child: Padding(padding: padding, child: child),
    );

    if (onTap == null) return content;
    return Clickable(
      onPressed: onTap,
      mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
      child: content,
    );
  }
}

/// Uppercase tracked section header matching shadcn New York hierarchy.
class NySectionHeader extends StatelessWidget {
  const NySectionHeader({
    super.key,
    required this.label,
    this.trailing,
  });

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: cs.mutedForeground,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Clean New York header bar with safe-area top padding and hairline bottom divider.
class NyHeaderBar extends StatelessWidget {
  const NyHeaderBar({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.showBack = false,
    this.onBack,
    this.trailing = const [],
    this.bottom,
  });

  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final bool showBack;
  final VoidCallback? onBack;
  final List<Widget> trailing;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      color: cs.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  if (showBack) ...[
                    Tooltip(
                      tooltip: const TooltipContainer(
                        child: Text('Back'),
                      ).call,
                      child: Semantics(
                        button: true,
                        label: 'Back',
                        child: IconButton.outline(
                          size: ButtonSize.small,
                          onPressed:
                              onBack ??
                              () {
                                final router = GoRouter.maybeOf(context);
                                if (router != null && router.canPop()) {
                                  router.pop();
                                } else {
                                  Navigator.of(context).maybePop();
                                }
                              },
                          icon: const Icon(LucideIcons.chevronLeft, size: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: cs.foreground,
                          ),
                        ),
                        if (subtitleWidget != null) ...[
                          const SizedBox(height: 2),
                          subtitleWidget!,
                        ] else if (subtitle != null &&
                            subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 1),
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.mutedForeground,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (trailing.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    for (var i = 0; i < trailing.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      trailing[i],
                    ],
                  ],
                ],
              ),
            ),
            ?bottom,
            const Divider(),
          ],
        ),
      ),
    );
  }
}

/// Simple progress bar matching shadcn New York slim rounded bar.
class NyProgressBar extends StatelessWidget {
  const NyProgressBar({
    super.key,
    required this.value,
    this.height = 6,
    this.color,
    this.trackColor,
  });

  final double value;
  final double height;
  final Color? color;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final clamped = value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: Container(
        height: height,
        width: double.infinity,
        color: trackColor ?? cs.muted,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: clamped,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: color ?? cs.primary,
              borderRadius: BorderRadius.circular(height / 2),
            ),
          ),
        ),
      ),
    );
  }
}

/// Safe-area-aware bottom footer action container with hairline top divider.
class NyBottomActionBar extends StatelessWidget {
  const NyBottomActionBar({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 12),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(),
        SafeArea(
          top: false,
          child: Padding(padding: padding, child: child),
        ),
      ],
    );
  }
}

/// Select/picker trigger field matching shadcn New York dropdown geometry.
class NySelectTrigger extends StatelessWidget {
  const NySelectTrigger({
    super.key,
    required this.leadingIcon,
    required this.label,
    this.isPlaceholder = false,
    this.borderColor,
    this.backgroundColor,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
    this.fontSize = 13,
    this.fontWeight,
  });

  final IconData leadingIcon;
  final String label;
  final bool isPlaceholder;
  final Color? borderColor;
  final Color? backgroundColor;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final FontWeight? fontWeight;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: Clickable(
        onPressed: onTap,
        mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: backgroundColor ?? cs.card,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: borderColor ?? cs.border),
          ),
          child: Row(
            children: [
              Icon(leadingIcon, size: 15, color: cs.mutedForeground),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight:
                        fontWeight ??
                        (isPlaceholder ? FontWeight.w400 : FontWeight.w600),
                    color: isPlaceholder ? cs.mutedForeground : cs.foreground,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                LucideIcons.chevronDown,
                size: 15,
                color: cs.mutedForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
