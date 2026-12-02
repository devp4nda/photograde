import 'package:material_ui/material_ui.dart' as m;
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../theme/app_theme.dart';

/// Scoped Material environment bridging `shadcn_flutter` themes for `printing`'s `PdfPreview`.
class MaterialBridgeScope extends StatelessWidget {
  const MaterialBridgeScope({
    super.key,
    required this.child,
    this.backgroundColor,
  });

  final Widget child;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = AppTheme.isDark(context);

    final materialColorScheme = isDark
        ? m.ColorScheme.dark(
            primary: cs.primary,
            onPrimary: cs.primaryForeground,
            surface: cs.background,
            onSurface: cs.foreground,
          )
        : m.ColorScheme.light(
            primary: cs.primary,
            onPrimary: cs.primaryForeground,
            surface: cs.background,
            onSurface: cs.foreground,
          );

    return Localizations(
      locale: const Locale('en', 'US'),
      delegates: const [
        m.DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      child: m.Theme(
        data: m.ThemeData(
          useMaterial3: true,
          brightness: isDark ? Brightness.dark : Brightness.light,
          colorScheme: materialColorScheme,
        ),
        child: m.ScaffoldMessenger(
          child: m.Material(
            color: backgroundColor ?? cs.muted,
            child: child,
          ),
        ),
      ),
    );
  }
}
