import '../../models/entities.dart';
import '../app_database.dart';

class SubmissionRepository {
  SubmissionRepository(this._database);

  final AppDatabase _database;

  Future<List<SubmissionWithResponses>> listForExam(String examId) async {
    final rows = await _database.db.rawQuery(
      '''
      SELECT s.*, COALESCE(st.student_code, '') AS student_code
      FROM submissions s
      LEFT JOIN students st ON st.id = s.student_id
      WHERE s.exam_id = ?
      ORDER BY s.graded_at DESC
    ''',
      [examId],
    );

    if (rows.isEmpty) return const [];

    final respRows = await _database.db.rawQuery(
      '''
      SELECT gr.*
      FROM graded_responses gr
      INNER JOIN submissions s ON s.id = gr.submission_id
      WHERE s.exam_id = ?
      ORDER BY gr.submission_id ASC, gr.question_number ASC
    ''',
      [examId],
    );

    final bySubmission = <String, List<GradedResponse>>{};
    for (final r in respRows) {
      final resp = GradedResponse.fromMap(r);
      bySubmission.putIfAbsent(resp.submissionId, () => []).add(resp);
    }

    return rows.map((row) {
      final sub = Submission.fromMap(row);
      return SubmissionWithResponses(
        submission: sub,
        responses: bySubmission[sub.id] ?? const [],
        studentCode: (row['student_code'] as String?) ?? '',
      );
    }).toList();
  }

  Future<SubmissionWithResponses?> getSubmission(String submissionId) async {
    final rows = await _database.db.rawQuery(
      '''
      SELECT s.*, COALESCE(st.student_code, '') AS student_code
      FROM submissions s
      LEFT JOIN students st ON st.id = s.student_id
      WHERE s.id = ?
      LIMIT 1
    ''',
      [submissionId],
    );
    if (rows.isEmpty) return null;
    final respRows = await _database.db.query(
      'graded_responses',
      where: 'submission_id = ?',
      whereArgs: [submissionId],
      orderBy: 'question_number ASC',
    );
    return SubmissionWithResponses(
      submission: Submission.fromMap(rows.first),
      responses: respRows.map(GradedResponse.fromMap).toList(),
      studentCode: (rows.first['student_code'] as String?) ?? '',
    );
  }

  Future<Submission?> findExistingForStudent({
    required String examId,
    required String studentId,
    String? excludeSubmissionId,
  }) async {
    final rows = await _database.db.query(
      'submissions',
      where: excludeSubmissionId == null
          ? 'exam_id = ? AND student_id = ?'
          : 'exam_id = ? AND student_id = ? AND id != ?',
      whereArgs: excludeSubmissionId == null
          ? [examId, studentId]
          : [examId, studentId, excludeSubmissionId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Submission.fromMap(rows.first);
  }

  Future<void> saveSubmission({
    required Submission submission,
    required List<GradedResponse> responses,
    String? replaceSubmissionId,
  }) async {
    await _database.db.transaction((txn) async {
      if (replaceSubmissionId != null &&
          replaceSubmissionId != submission.id) {
        await txn.delete(
          'submissions',
          where: 'id = ?',
          whereArgs: [replaceSubmissionId],
        );
      }
      final updated = await txn.update(
        'submissions',
        submission.toMap(),
        where: 'id = ?',
        whereArgs: [submission.id],
      );
      if (updated == 0) {
        await txn.insert('submissions', submission.toMap());
      }
      await txn.delete(
        'graded_responses',
        where: 'submission_id = ?',
        whereArgs: [submission.id],
      );
      if (responses.isNotEmpty) {
        final batch = txn.batch();
        for (final resp in responses) {
          batch.insert(
            'graded_responses',
            resp.copyWith(submissionId: submission.id).toMap(),
          );
        }
        await batch.commit(noResult: true);
      }
    });
  }

  Future<void> deleteSubmission(String submissionId) async {
    await _database.db.delete(
      'submissions',
      where: 'id = ?',
      whereArgs: [submissionId],
    );
  }
}
