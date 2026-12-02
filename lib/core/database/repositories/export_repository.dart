import '../../models/entities.dart';
import '../app_database.dart';

class ExportRepository {
  ExportRepository(this._database);

  final AppDatabase _database;

  Future<List<ExportRecord>> listForExam(String examId) async {
    final rows = await _database.db.query(
      'export_records',
      where: 'exam_id = ?',
      whereArgs: [examId],
      orderBy: 'created_at DESC',
    );
    return rows.map(ExportRecord.fromMap).toList();
  }

  Future<void> addRecord(ExportRecord record) async {
    await _database.db.insert('export_records', record.toMap());
  }

  Future<void> deleteRecord(String id) async {
    await _database.db.delete(
      'export_records',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
