import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Persistence contract for the user's Light / Dark / System preference.
abstract interface class ThemeModeStorage {
  Future<ThemeMode> load();

  Future<void> save(ThemeMode mode);
}

/// Offline filesystem implementation persisted inside app documents.
class FileThemeModeStorage implements ThemeModeStorage {
  const FileThemeModeStorage({this.fileName = 'photograde_theme_mode.txt'});

  final String fileName;

  @override
  Future<ThemeMode> load() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, fileName));
      if (!await file.exists()) return ThemeMode.system;
      final raw = (await file.readAsString()).trim();
      return switch (raw) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
    } on Object catch (_) {
      return ThemeMode.system;
    }
  }

  @override
  Future<void> save(ThemeMode mode) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, fileName));
      final raw = switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };
      await file.writeAsString(raw, flush: true);
    } on Object catch (_) {
      // Ignore persistence errors in headless/test environments.
    }
  }
}

/// Deterministic in-memory storage used in widget and unit tests.
class InMemoryThemeModeStorage implements ThemeModeStorage {
  InMemoryThemeModeStorage([this._mode = ThemeMode.system]);

  ThemeMode _mode;

  ThemeMode get current => _mode;

  @override
  Future<ThemeMode> load() async => _mode;

  @override
  Future<void> save(ThemeMode mode) async {
    _mode = mode;
  }
}
