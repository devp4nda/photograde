import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../theme/app_theme.dart';

/// Crisp segmented tab rail (`ny-tabs` / `ny-tab-on`) matching shadcn New York.
class NySegmentedBar<T> extends StatelessWidget {
  const NySegmentedBar({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.scrollable = false,
  });

  final T value;
  final List<({T value, String label, IconData? icon})> items;
  final ValueChanged<T> onChanged;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    Widget buildChip(({T value, String label, IconData? icon}) item) {
      final selected = item.value == value;
      final content = AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: EdgeInsets.symmetric(
          horizontal: scrollable ? 12 : 8,
          vertical: 7,
        ),
        decoration: BoxDecoration(
          color: selected ? cs.background : Colors.transparent,
          borderRadius: BorderRadius.circular(5),
          boxShadow: selected ? AppTheme.cardShadow(context) : null,
        ),
        child: Row(
          mainAxisSize: scrollable ? MainAxisSize.min : MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (item.icon != null) ...[
              Icon(
                item.icon,
                size: 14,
                color: selected ? cs.foreground : cs.mutedForeground,
              ),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? cs.foreground : cs.mutedForeground,
                  ),
                ),
              ),
            ),
          ],
        ),
      );

      final clickable = Semantics(
        button: true,
        selected: selected,
        label: item.label,
        child: Clickable(
          onPressed: () => onChanged(item.value),
          mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
          child: content,
        ),
      );
      return scrollable ? clickable : Expanded(child: clickable);
    }

    final bar = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: cs.muted,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: scrollable ? MainAxisSize.min : MainAxisSize.max,
        children: [for (final item in items) buildChip(item)],
      ),
    );

    if (!scrollable) return bar;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: bar,
    );
  }
}

/// Labeled shadcn `TextField` with optional inline helper and validation error.
class NyFormField extends StatelessWidget {
  const NyFormField({
    super.key,
    required this.label,
    required this.controller,
    this.placeholder,
    this.helperText,
    this.errorText,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.autofocus = false,
    this.onChanged,
    this.leading,
  });

  final String label;
  final TextEditingController controller;
  final String? placeholder;
  final String? helperText;
  final String? errorText;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasError = errorText != null && errorText!.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: hasError ? AppTheme.danger(context) : cs.foreground,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          autofocus: autofocus,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          onChanged: onChanged,
          placeholder: placeholder != null ? Text(placeholder!) : null,
          features: [
            if (leading != null) InputFeature.leading(leading!),
          ],
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppTheme.danger(context),
            ),
          ),
        ] else if (helperText != null && helperText!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            helperText!,
            style: TextStyle(
              fontSize: 11.5,
              color: cs.mutedForeground,
            ),
          ),
        ],
      ],
    );
  }
}

/// Compact search bar built on shadcn `TextField` with reactive clear icon.
class NySearchField extends StatelessWidget {
  const NySearchField({
    super.key,
    required this.controller,
    required this.placeholder,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String placeholder;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (_, value, _) {
        return TextField(
          controller: controller,
          onChanged: onChanged,
          placeholder: Text(placeholder),
          features: [
            InputFeature.leading(
              Icon(LucideIcons.search, size: 15, color: cs.mutedForeground),
            ),
            if (value.text.isNotEmpty)
              InputFeature.trailing(
                Semantics(
                  button: true,
                  label: 'Clear search',
                  child: Clickable(
                    onPressed: () {
                      controller.clear();
                      onChanged('');
                    },
                    mouseCursor: const WidgetStatePropertyAll(
                      SystemMouseCursors.click,
                    ),
                    child: Icon(
                      LucideIcons.x,
                      size: 14,
                      color: cs.mutedForeground,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
