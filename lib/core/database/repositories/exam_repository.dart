import 'package:uuid/uuid.dart';

import '../../models/db_codec.dart';
import '../../models/entities.dart';
import '../../models/enums.dart';
import '../app_database.dart';

const _defaultUuid = Uuid();

class ExamRepository {
  ExamRepository(this._database, {String Function()? idGenerator})
    : _generateId = idGenerator ?? _defaultUuid.v4;

  final AppDatabase _database;
  final String Function() _generateId;

  Future<List<ExamSummary>> listExamsForClass(String classId) async {
    final rows = await _database.db.rawQuery(
      '''
      SELECT e.*,
        COALESCE(kc.cnt, 0) AS key_count,
        COALESCE(ss.cnt, 0) AS sub_count,
        ss.avg_percent AS avg_percent
      FROM exams e
      LEFT JOIN (
        SELECT exam_id, COUNT(*) AS cnt FROM answer_key_items GROUP BY exam_id
      ) kc ON kc.exam_id = e.id
      LEFT JOIN (
        SELECT exam_id, COUNT(*) AS cnt, AVG(percentage) AS avg_percent
        FROM submissions
        GROUP BY exam_id
      ) ss ON ss.exam_id = e.id
      WHERE e.class_id = ?
      ORDER BY e.exam_date DESC, e.updated_at DESC
    ''',
      [classId],
    );
    return rows.map((row) {
      return ExamSummary(
        exam: Exam.fromMap(row),
        keyItemCount: (row['key_count'] as num?)?.toInt() ?? 0,
        submissionCount: (row['sub_count'] as num?)?.toInt() ?? 0,
        averagePercent: (row['avg_percent'] as num?)?.toDouble(),
      );
    }).toList();
  }

  Future<List<({Exam exam, String className})>> listAllExamsWithClass() async {
    final rows = await _database.db.rawQuery('''
      SELECT e.*, c.name AS class_name
      FROM exams e
      INNER JOIN classes c ON c.id = e.class_id
      ORDER BY e.updated_at DESC
    ''');
    return rows
        .map(
          (row) => (
            exam: Exam.fromMap(row),
            className: (row['class_name'] as String?) ?? '',
          ),
        )
        .toList();
  }

  /// Returns the most recently active exam that has an answer key ready to grade.
  Future<ActiveExamResume?> getActiveExamResume() async {
    final rows = await _database.db.rawQuery('''
      SELECT e.*,
        c.name AS class_name,
        kc.cnt AS key_count,
        COALESCE(ss.cnt, 0) AS sub_count,
        COALESCE(sc.cnt, 0) AS student_count,
        COALESCE(ss.last_sub, e.updated_at) AS last_activity
      FROM exams e
      INNER JOIN classes c ON c.id = e.class_id
      INNER JOIN (
        SELECT exam_id, COUNT(*) AS cnt
        FROM answer_key_items
        GROUP BY exam_id
        HAVING COUNT(*) > 0
      ) kc ON kc.exam_id = e.id
      LEFT JOIN (
        SELECT exam_id, COUNT(*) AS cnt, MAX(updated_at) AS last_sub
        FROM submissions
        GROUP BY exam_id
      ) ss ON ss.exam_id = e.id
      LEFT JOIN (
        SELECT class_id, COUNT(*) AS cnt
        FROM students
        GROUP BY class_id
      ) sc ON sc.class_id = e.class_id
      ORDER BY last_activity DESC
      LIMIT 1
    ''');
    if (rows.isEmpty) return null;
    final row = rows.first;
    return ActiveExamResume(
      exam: Exam.fromMap(row),
      className: (row['class_name'] as String?) ?? '',
      keyItemCount: (row['key_count'] as num?)?.toInt() ?? 0,
      submissionCount: (row['sub_count'] as num?)?.toInt() ?? 0,
      studentCount: (row['student_count'] as num?)?.toInt() ?? 0,
    );
  }

  Future<Exam?> getExam(String examId) async {
    final rows = await _database.db.query(
      'exams',
      where: 'id = ?',
      whereArgs: [examId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Exam.fromMap(rows.first);
  }

  Future<Exam> upsertExam({
    String? id,
    required String classId,
    required String title,
    required int totalItems,
    required SheetMode sheetMode,
    required OmrTemplateType omrTemplateType,
    required double passingPercent,
    required double defaultPoints,
    required DateTime examDate,
    int choiceCount = 5,
    int? maxAllowedErasures = 0,
    int sheetColumns = 3,
    int rowsPerColumn = 20,
    String? calibrationJson,
  }) async {
    final now = DateTime.now();
    final exam = Exam(
      id: id ?? _generateId(),
      classId: classId,
      title: title.trim(),
      totalItems: totalItems,
      sheetMode: sheetMode,
      omrTemplateType: omrTemplateType,
      passingPercent: passingPercent,
      defaultPoints: defaultPoints,
      examDate: examDate,
      updatedAt: now,
      choiceCount: choiceCount,
      maxAllowedErasures: maxAllowedErasures,
      sheetColumns: sheetColumns,
      rowsPerColumn: rowsPerColumn,
      calibrationJson: calibrationJson,
    );
    await _database.db.transaction((txn) async {
      final updated = id == null
          ? 0
          : await txn.update(
              'exams',
              exam.toMap(),
              where: 'id = ?',
              whereArgs: [exam.id],
            );
      if (updated == 0) {
        await txn.insert('exams', exam.toMap());
      }
    });
    return exam;
  }

  Future<void> updateExamCalibration({
    required String examId,
    required String? calibrationJson,
  }) async {
    await _database.db.update(
      'exams',
      {
        'calibration_json': calibrationJson,
        'updated_at': DbCodec.encodeUtc(DateTime.now()),
      },
      where: 'id = ?',
      whereArgs: [examId],
    );
  }

  Future<void> updateExamSheetMode({
    required String examId,
    required SheetMode sheetMode,
  }) async {
    await _database.db.update(
      'exams',
      {
        'sheet_mode': sheetMode.dbValue,
        'updated_at': DbCodec.encodeUtc(DateTime.now()),
      },
      where: 'id = ?',
      whereArgs: [examId],
    );
  }

  Future<void> deleteExam(String examId) async {
    await _database.db.delete('exams', where: 'id = ?', whereArgs: [examId]);
  }

  Future<List<AnswerKeyItem>> getAnswerKey(String examId) async {
    final rows = await _database.db.query(
      'answer_key_items',
      where: 'exam_id = ?',
      whereArgs: [examId],
      orderBy: 'question_number ASC',
    );
    return rows.map(AnswerKeyItem.fromMap).toList();
  }

  Future<void> replaceAnswerKey({
    required String examId,
    required List<AnswerKeyItem> items,
    OmrTemplateType? omrTemplateType,
  }) async {
    await _database.db.transaction((txn) async {
      await txn.delete(
        'answer_key_items',
        where: 'exam_id = ?',
        whereArgs: [examId],
      );
      if (items.isNotEmpty) {
        final batch = txn.batch();
        for (final item in items) {
          batch.insert(
            'answer_key_items',
            item.copyWith(examId: examId).toMap(),
          );
        }
        await batch.commit(noResult: true);
      }
      await txn.update(
        'exams',
        {
          'total_items': items.length,
          if (omrTemplateType != null) 'omr_template_id': omrTemplateType.id,
          'updated_at': DbCodec.encodeUtc(DateTime.now()),
        },
        where: 'id = ?',
        whereArgs: [examId],
      );
    });
  }
}
