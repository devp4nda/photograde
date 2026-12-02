import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Local SQLite database wrapper for PhotoGrade (Schema v3).
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const String databaseName = 'photograde.db';
  static const int databaseVersion = 3;

  static final List<(int version, Future<void> Function(Database db) step)>
  _migrations = [
    (2, _migrateToV2),
    (3, _migrateToV3),
  ];

  /// Opens (or creates/migrates) the production on-device database.
  static Future<AppDatabase> open() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(docsDir.path, databaseName);
    final db = await openDatabase(
      dbPath,
      version: databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        try {
          await db.rawQuery('PRAGMA journal_mode = WAL');
        } on Object catch (_) {
          // In-memory databases or restricted builds may not support WAL.
        }
      },
      onCreate: (db, version) => createSchema(db),
      onUpgrade: (db, oldVersion, newVersion) =>
          migrateSchema(db, oldVersion, newVersion),
    );
    return AppDatabase._(db);
  }

  /// Wraps an already-opened database (useful for in-memory tests).
  factory AppDatabase.forTesting(Database db) => AppDatabase._(db);

  /// Creates all v3 tables and indexes.
  static Future<void> createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE classes (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        subject TEXT NOT NULL DEFAULT '',
        school_year TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'local_only'
      )
    ''');

    await db.execute('''
      CREATE TABLE students (
        id TEXT PRIMARY KEY,
        class_id TEXT NOT NULL,
        student_code TEXT NOT NULL DEFAULT '',
        full_name TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'local_only',
        FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE exams (
        id TEXT PRIMARY KEY,
        class_id TEXT NOT NULL,
        title TEXT NOT NULL,
        total_items INTEGER NOT NULL,
        sheet_mode TEXT NOT NULL,
        omr_template_id TEXT NOT NULL,
        passing_percent REAL NOT NULL,
        default_points REAL NOT NULL DEFAULT 1.0,
        exam_date TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        choice_count INTEGER NOT NULL DEFAULT 5,
        max_allowed_erasures INTEGER DEFAULT 0,
        sheet_columns INTEGER NOT NULL DEFAULT 3,
        rows_per_column INTEGER NOT NULL DEFAULT 20,
        calibration_json TEXT,
        sync_status TEXT NOT NULL DEFAULT 'local_only',
        FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE answer_key_items (
        id TEXT PRIMARY KEY,
        exam_id TEXT NOT NULL,
        question_number INTEGER NOT NULL,
        correct_choice TEXT NOT NULL,
        points REAL NOT NULL DEFAULT 1.0,
        UNIQUE(exam_id, question_number),
        FOREIGN KEY (exam_id) REFERENCES exams(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE submissions (
        id TEXT PRIMARY KEY,
        exam_id TEXT NOT NULL,
        student_id TEXT,
        student_name_snapshot TEXT NOT NULL,
        scan_mode TEXT NOT NULL,
        image_path TEXT,
        earned_points REAL NOT NULL,
        max_points REAL NOT NULL,
        percentage REAL NOT NULL,
        passed INTEGER NOT NULL,
        flagged_count INTEGER NOT NULL DEFAULT 0,
        erasure_count INTEGER NOT NULL DEFAULT 0,
        graded_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'local_only',
        FOREIGN KEY (exam_id) REFERENCES exams(id) ON DELETE CASCADE,
        FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE graded_responses (
        id TEXT PRIMARY KEY,
        submission_id TEXT NOT NULL,
        question_number INTEGER NOT NULL,
        detected_choice TEXT,
        final_choice TEXT,
        status TEXT NOT NULL,
        confidence REAL NOT NULL DEFAULT 1.0,
        is_correct INTEGER NOT NULL,
        points_earned REAL NOT NULL,
        manually_overridden INTEGER NOT NULL DEFAULT 0,
        has_erasure INTEGER NOT NULL DEFAULT 0,
        invalidated_by_erasure INTEGER NOT NULL DEFAULT 0,
        UNIQUE(submission_id, question_number),
        FOREIGN KEY (submission_id) REFERENCES submissions(id) ON DELETE CASCADE
      )
    ''');

    await _createExportRecordsTable(db);

    await ensureIndexes(db);
  }

  static Future<void> _createExportRecordsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS export_records (
        id TEXT PRIMARY KEY,
        exam_id TEXT NOT NULL,
        format TEXT NOT NULL,
        file_name TEXT NOT NULL,
        file_path TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (exam_id) REFERENCES exams(id) ON DELETE CASCADE
      )
    ''');
  }

  /// Creates or reconciles indexes for v3 schema performance and FK cascades.
  static Future<void> ensureIndexes(Database db) async {
    await db.execute('DROP INDEX IF EXISTS idx_responses_sub');
    await db.execute('DROP INDEX IF EXISTS idx_students_class');

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_students_class ON students(class_id, full_name COLLATE NOCASE)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_exams_class ON exams(class_id, exam_date)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_exams_updated ON exams(updated_at DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_submissions_exam ON submissions(exam_id, graded_at)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_submissions_student ON submissions(student_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_submissions_exam_student ON submissions(exam_id, student_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_exports_exam ON export_records(exam_id, created_at DESC)',
    );
  }

  /// Applies incremental registered schema migrations cleanly.
  static Future<void> migrateSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    for (final (version, step) in _migrations) {
      if (oldVersion < version && newVersion >= version) {
        await step(db);
      }
    }
  }

  static Future<void> _migrateToV2(Database db) async {
    await db.execute(
      'ALTER TABLE exams ADD COLUMN choice_count INTEGER NOT NULL DEFAULT 5',
    );
    await db.execute(
      'ALTER TABLE exams ADD COLUMN max_allowed_erasures INTEGER DEFAULT 0',
    );
    await db.execute(
      'ALTER TABLE exams ADD COLUMN sheet_columns INTEGER NOT NULL DEFAULT 3',
    );
    await db.execute(
      'ALTER TABLE exams ADD COLUMN rows_per_column INTEGER NOT NULL DEFAULT 20',
    );
    await db.execute('ALTER TABLE exams ADD COLUMN calibration_json TEXT');
    await db.execute(
      'ALTER TABLE submissions ADD COLUMN erasure_count INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute(
      'ALTER TABLE graded_responses ADD COLUMN has_erasure INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute(
      'ALTER TABLE graded_responses ADD COLUMN invalidated_by_erasure INTEGER NOT NULL DEFAULT 0',
    );
  }

  static Future<void> _migrateToV3(Database db) async {
    await _createExportRecordsTable(db);
    await ensureIndexes(db);
  }

  Future<void> close() => db.close();
}
