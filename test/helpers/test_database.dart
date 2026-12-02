import 'package:photograde/core/database/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Opens an isolated in-memory SQLite FFI database initialized with the
/// current [AppDatabase.databaseVersion] schema and foreign-key enforcement.
Future<AppDatabase> openInMemoryTestDatabase() async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: AppDatabase.databaseVersion,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: (d, _) => AppDatabase.createSchema(d),
    ),
  );
  return AppDatabase.forTesting(db);
}
