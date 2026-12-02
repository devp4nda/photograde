import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/entities.dart';
import '../../../core/providers.dart';

final classCommandsProvider = Provider<ClassCommands>(ClassCommands.new);

/// Centralizes class and student roster mutations + provider cache invalidations.
class ClassCommands {
  ClassCommands(this._ref);

  final Ref _ref;

  Future<SchoolClass> upsertClass({
    String? id,
    required String name,
    String subject = '',
    String schoolYear = '',
  }) async {
    final saved = await _ref
        .read(classRepositoryProvider)
        .upsertClass(id: id, name: name, subject: subject, schoolYear: schoolYear);
    _ref.invalidate(classSummariesProvider);
    _ref.invalidate(activeExamResumeProvider);
    if (id != null) {
      _ref.invalidate(classDetailProvider(id));
      _ref.invalidate(allExamsProvider);
    }
    return saved;
  }

  Future<void> deleteClass(String classId) async {
    await _ref.read(classRepositoryProvider).deleteClass(classId);
    _ref.invalidate(classSummariesProvider);
    _ref.invalidate(allExamsProvider);
    _ref.invalidate(activeExamResumeProvider);
    _ref.invalidate(classDetailProvider(classId));
    _ref.invalidate(classStudentsProvider(classId));
    _ref.invalidate(classExamsProvider(classId));
  }

  Future<Student> upsertStudent({
    String? id,
    required String classId,
    required String fullName,
    String studentCode = '',
  }) async {
    final saved = await _ref
        .read(classRepositoryProvider)
        .upsertStudent(
          id: id,
          classId: classId,
          fullName: fullName,
          studentCode: studentCode,
        );
    _invalidateRoster(classId);
    return saved;
  }

  Future<void> deleteStudent({
    required String classId,
    required String studentId,
  }) async {
    await _ref.read(classRepositoryProvider).deleteStudent(studentId);
    _invalidateRoster(classId);
  }

  Future<int> importRoster({
    required String classId,
    required List<({String studentCode, String fullName})> entries,
  }) async {
    final inserted = await _ref
        .read(classRepositoryProvider)
        .importStudentsBulk(classId: classId, entries: entries);
    _invalidateRoster(classId);
    return inserted;
  }

  void _invalidateRoster(String classId) {
    _ref.invalidate(classStudentsProvider(classId));
    _ref.invalidate(classSummariesProvider);
    _ref.invalidate(activeExamResumeProvider);
  }
}
