import 'db_codec.dart';
import 'enums.dart';

class Student {
  const Student({
    required this.id,
    required this.classId,
    required this.studentCode,
    required this.fullName,
    required this.updatedAt,
    this.syncStatus = SyncStatus.localOnly,
  });

  final String id;
  final String classId;
  final String studentCode;
  final String fullName;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  Student copyWith({
    String? id,
    String? classId,
    String? studentCode,
    String? fullName,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return Student(
      id: id ?? this.id,
      classId: classId ?? this.classId,
      studentCode: studentCode ?? this.studentCode,
      fullName: fullName ?? this.fullName,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'class_id': classId,
    'student_code': studentCode,
    'full_name': fullName,
    'updated_at': DbCodec.encodeUtc(updatedAt),
    'sync_status': syncStatus.dbValue,
  };

  factory Student.fromMap(Map<String, Object?> map) => Student(
    id: map['id']! as String,
    classId: map['class_id']! as String,
    studentCode: (map['student_code'] as String?) ?? '',
    fullName: map['full_name']! as String,
    updatedAt: DbCodec.decodeLocal(map['updated_at']),
    syncStatus: SyncStatus.fromDb(map['sync_status'] as String?),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Student &&
          id == other.id &&
          classId == other.classId &&
          studentCode == other.studentCode &&
          fullName == other.fullName &&
          updatedAt == other.updatedAt &&
          syncStatus == other.syncStatus;

  @override
  int get hashCode =>
      Object.hash(id, classId, studentCode, fullName, updatedAt, syncStatus);

  @override
  String toString() => 'Student($id, $fullName)';
}
