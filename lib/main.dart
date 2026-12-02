import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'core/providers.dart';
import 'core/theme/theme_mode_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const themeStorage = FileThemeModeStorage();
  final (database, initialThemeMode) = await (
    AppDatabase.open(),
    themeStorage.load(),
  ).wait;

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        themeModeStorageProvider.overrideWithValue(themeStorage),
        initialThemeModeProvider.overrideWithValue(initialThemeMode),
      ],
      child: const PhotoGradeApp(),
    ),
  );
}
