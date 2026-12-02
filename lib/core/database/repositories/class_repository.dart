import 'package:uuid/uuid.dart';

import '../../models/entities.dart';
import '../app_database.dart';

const _defaultUuid = Uuid();

class ClassRepository {
  ClassRepository(this._database, {String Function()? idGenerator})
    : _generateId = idGenerator ?? _defaultUuid.v4;

  final AppDatabase _database;
  final String Function() _generateId;

  Future<List<ClassSummary>> listClassSummaries() async {
    final rows = await _database.db.rawQuery('''
      SELECT c.*,
        COALESCE(sc.cnt, 0) AS student_count,
        COALESCE(ec.cnt, 0) AS exam_count,
        ca.avg_percent AS avg_percent
      FROM classes c
      LEFT JOIN (
        SELECT class_id, COUNT(*) AS cnt FROM students GROUP BY class_id
      ) sc ON sc.class_id = c.id
      LEFT JOIN (
        SELECT class_id, COUNT(*) AS cnt FROM exams GROUP BY class_id
      ) ec ON ec.class_id = c.id
      LEFT JOIN (
        SELECT ex.class_id AS class_id, AVG(sub.percentage) AS avg_percent
        FROM submissions sub
        INNER JOIN exams ex ON ex.id = sub.exam_id
        GROUP BY ex.class_id
      ) ca ON ca.class_id = c.id
      ORDER BY c.updated_at DESC
    ''');
    return rows.map((row) {
      return ClassSummary(
        schoolClass: SchoolClass.fromMap(row),
        studentCount: (row['student_count'] as num?)?.toInt() ?? 0,
        examCount: (row['exam_count'] as num?)?.toInt() ?? 0,
        averagePercent: (row['avg_percent'] as num?)?.toDouble(),
      );
    }).toList();
  }

  Future<SchoolClass?> getClass(String classId) async {
    final rows = await _database.db.query(
      'classes',
      where: 'id = ?',
      whereArgs: [classId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return SchoolClass.fromMap(rows.first);
  }

  Future<SchoolClass> upsertClass({
    String? id,
    required String name,
    String subject = '',
    String schoolYear = '',
  }) {
    final now = DateTime.now();
    return _database.db.transaction((txn) async {
      if (id != null) {
        final existingRows = await txn.query(
          'classes',
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (existingRows.isNotEmpty) {
          final updated = SchoolClass.fromMap(existingRows.first).copyWith(
            name: name.trim(),
            subject: subject.trim(),
            schoolYear: schoolYear.trim(),
            updatedAt: now,
          );
          await txn.update(
            'classes',
            updated.toMap(),
            where: 'id = ?',
            whereArgs: [id],
          );
          return updated;
        }
      }

      final created = SchoolClass(
        id: id ?? _generateId(),
        name: name.trim(),
        subject: subject.trim(),
        schoolYear: schoolYear.trim(),
        createdAt: now,
        updatedAt: now,
      );
      await txn.insert('classes', created.toMap());
      return created;
    });
  }

  Future<void> deleteClass(String classId) async {
    await _database.db.delete(
      'classes',
      where: 'id = ?',
      whereArgs: [classId],
    );
  }

  Future<List<Student>> listStudents(String classId) async {
    final rows = await _database.db.query(
      'students',
      where: 'class_id = ?',
      whereArgs: [classId],
      orderBy: 'full_name COLLATE NOCASE ASC',
    );
    return rows.map(Student.fromMap).toList();
  }

  Future<Student> upsertStudent({
    String? id,
    required String classId,
    required String fullName,
    String studentCode = '',
  }) async {
    final now = DateTime.now();
    final student = Student(
      id: id ?? _generateId(),
      classId: classId,
      studentCode: studentCode.trim(),
      fullName: fullName.trim(),
      updatedAt: now,
    );
    await _database.db.transaction((txn) async {
      final updated = id == null
          ? 0
          : await txn.update(
              'students',
              student.toMap(),
              where: 'id = ?',
              whereArgs: [student.id],
            );
      if (updated == 0) {
        await txn.insert('students', student.toMap());
      }
    });
    return student;
  }

  Future<int> importStudentsBulk({
    required String classId,
    required List<({String studentCode, String fullName})> entries,
  }) async {
    var inserted = 0;
    final now = DateTime.now();
    await _database.db.transaction((txn) async {
      final existingRows = await txn.query(
        'students',
        columns: ['full_name', 'student_code'],
        where: 'class_id = ?',
        whereArgs: [classId],
      );
      final existingNames = <String>{};
      final existingCodes = <String>{};
      for (final row in existingRows) {
        final name = (row['full_name'] as String?)?.trim().toLowerCase() ?? '';
        if (name.isNotEmpty) existingNames.add(name);
        final code =
            (row['student_code'] as String?)?.trim().toLowerCase() ?? '';
        if (code.isNotEmpty) existingCodes.add(code);
      }

      final batch = txn.batch();
      for (final entry in entries) {
        final name = entry.fullName.trim();
        final code = entry.studentCode.trim();
        if (name.isEmpty) continue;
        final duplicateName = existingNames.contains(name.toLowerCase());
        final duplicateCode =
            code.isNotEmpty && existingCodes.contains(code.toLowerCase());
        if (duplicateName || duplicateCode) continue;

        final student = Student(
          id: _generateId(),
          classId: classId,
          studentCode: code,
          fullName: name,
          updatedAt: now,
        );
        batch.insert('students', student.toMap());
        existingNames.add(name.toLowerCase());
        if (code.isNotEmpty) existingCodes.add(code.toLowerCase());
        inserted++;
      }
      if (inserted > 0) {
        await batch.commit(noResult: true);
      }
    });
    return inserted;
  }

  Future<void> deleteStudent(String studentId) async {
    await _database.db.delete(
      'students',
      where: 'id = ?',
      whereArgs: [studentId],
    );
  }
}
