import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../theme/app_theme.dart';

/// Descriptor for an action option inside [showNyActionSheet].
class NyActionOption<T> {
  const NyActionOption({
    required this.value,
    required this.label,
    required this.icon,
    this.isDestructive = false,
  });

  final T value;
  final String label;
  final IconData icon;
  final bool isDestructive;
}

/// Selectable radio/check tile matching shadcn New York option cards.
class NySelectableTile extends StatelessWidget {
  const NySelectableTile({
    super.key,
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.leadingIcon,
    this.showRadio = true,
    this.showCheck = false,
  });

  final bool selected;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final IconData? leadingIcon;
  final bool showRadio;
  final bool showCheck;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: Clickable(
        onPressed: onTap,
        mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? cs.muted.withValues(alpha: 0.65) : cs.card,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: selected ? cs.primary : cs.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (leadingIcon != null) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    leadingIcon,
                    size: 18,
                    color: selected ? cs.primary : cs.mutedForeground,
                  ),
                ),
                const SizedBox(width: 11),
              ] else if (showRadio) ...[
                Container(
                  width: 18,
                  height: 18,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? cs.primary : cs.mutedForeground,
                      width: selected ? 5 : 1.5,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                        color: cs.foreground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: cs.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              if (showCheck && selected) ...[
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(LucideIcons.check, size: 16, color: cs.primary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens a centered shadcn modal dialog returning a typed result.
Future<T?> showNyDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showOverlay<T>(
    context,
    DialogConfiguration(barrierDismissible: barrierDismissible),
    builder: builder,
  ).future;
}

/// Opens a bottom shadcn sheet overlay returning a typed result.
Future<T?> openNyBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool draggable = true,
  bool barrierDismissible = true,
}) {
  return showOverlay<T>(
    context,
    SheetConfiguration(
      position: OverlayPosition.bottom,
      draggable: draggable,
      barrierDismissible: barrierDismissible,
      useSafeArea: false,
    ),
    builder: builder,
  ).future;
}

/// Opens a compact New York action sheet returning the selected option's value.
Future<T?> showNyActionSheet<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  required List<NyActionOption<T>> options,
}) {
  final cs = Theme.of(context).colorScheme;
  return openNyBottomSheet<T>(
    context: context,
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: cs.foreground,
              ),
            ),
            if (subtitle != null && subtitle.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: cs.mutedForeground),
              ),
            ],
            const SizedBox(height: 12),
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              if (options[i].isDestructive)
                DestructiveButton(
                  alignment: Alignment.centerLeft,
                  onPressed: () => closeOverlay(ctx, options[i].value),
                  leading: Icon(options[i].icon, size: 15),
                  child: Text(options[i].label),
                )
              else
                OutlineButton(
                  alignment: Alignment.centerLeft,
                  onPressed: () => closeOverlay(ctx, options[i].value),
                  leading: Icon(options[i].icon, size: 15),
                  child: Text(options[i].label),
                ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Shows a crisp New York toast notification (with optional Undo/action button).
void showNyToast(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  bool isDestructive = false,
  Duration duration = const Duration(seconds: 4),
}) {
  showToast(
    context: context,
    location: ToastLocation.bottomCenter,
    showDuration: duration,
    builder: (ctx, overlay) {
      final cs = Theme.of(ctx).colorScheme;
      final bg = isDestructive ? AppTheme.danger(ctx) : cs.foreground;
      final fg = isDestructive ? const Color(0xFFFAFAFA) : cs.background;
      return SurfaceCard(
        filled: true,
        fillColor: bg,
        borderColor: cs.border,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                message,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: fg,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(width: 12),
              Semantics(
                button: true,
                label: actionLabel,
                child: Clickable(
                  onPressed: () {
                    overlay.close();
                    onAction();
                  },
                  mouseCursor: const WidgetStatePropertyAll(
                    SystemMouseCursors.click,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: fg.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      actionLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

/// Confirmation dialog for consequential delete/overwrite actions.
Future<bool> showConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  bool isDestructive = false,
}) async {
  final result = await showNyDialog<bool>(
    context: context,
    builder: (ctx) => ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          OutlineButton(
            onPressed: () => closeOverlay(ctx, false),
            child: const Text('Cancel'),
          ),
          if (isDestructive)
            DestructiveButton(
              onPressed: () => closeOverlay(ctx, true),
              child: Text(confirmLabel),
            )
          else
            PrimaryButton(
              onPressed: () => closeOverlay(ctx, true),
              child: Text(confirmLabel),
            ),
        ],
      ),
    ),
  );
  return result ?? false;
}
