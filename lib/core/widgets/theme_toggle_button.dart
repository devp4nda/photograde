import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../providers.dart';
import '../theme/app_theme.dart';
import 'ny_overlays.dart';

/// Light/Dark theme switcher button (tap toggles light/dark; long-press resets to System).
class NyThemeToggleButton extends ConsumerWidget {
  const NyThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = AppTheme.isDark(context);
    final mode = ref.watch(themeModeProvider);
    final tooltipText = switch (mode) {
      ThemeMode.system => 'Theme: System (tap to toggle, hold for System)',
      ThemeMode.light => 'Theme: Light (tap for Dark, hold for System)',
      ThemeMode.dark => 'Theme: Dark (tap for Light, hold for System)',
    };

    return Tooltip(
      tooltip: TooltipContainer(child: Text(tooltipText)).call,
      child: GestureDetector(
        onLongPress: () async {
          await ref.read(themeModeProvider.notifier).useSystem();
          if (context.mounted) {
            showNyToast(context, 'Theme set to follow system');
          }
        },
        child: IconButton.outline(
          size: ButtonSize.small,
          onPressed: () async {
            await ref
                .read(themeModeProvider.notifier)
                .toggleFromBrightness(isDark);
          },
          icon: Icon(
            isDark ? LucideIcons.sun : LucideIcons.moon,
            size: 16,
          ),
        ),
      ),
    );
  }
}
