import 'db_codec.dart';
import 'enums.dart';

class SchoolClass {
  const SchoolClass({
    required this.id,
    required this.name,
    required this.subject,
    required this.schoolYear,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.localOnly,
  });

  final String id;
  final String name;
  final String subject;
  final String schoolYear;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  SchoolClass copyWith({
    String? id,
    String? name,
    String? subject,
    String? schoolYear,
    DateTime? createdAt,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return SchoolClass(
      id: id ?? this.id,
      name: name ?? this.name,
      subject: subject ?? this.subject,
      schoolYear: schoolYear ?? this.schoolYear,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'subject': subject,
    'school_year': schoolYear,
    'created_at': DbCodec.encodeUtc(createdAt),
    'updated_at': DbCodec.encodeUtc(updatedAt),
    'sync_status': syncStatus.dbValue,
  };

  factory SchoolClass.fromMap(Map<String, Object?> map) => SchoolClass(
    id: map['id']! as String,
    name: map['name']! as String,
    subject: (map['subject'] as String?) ?? '',
    schoolYear: (map['school_year'] as String?) ?? '',
    createdAt: DbCodec.decodeLocal(map['created_at']),
    updatedAt: DbCodec.decodeLocal(map['updated_at']),
    syncStatus: SyncStatus.fromDb(map['sync_status'] as String?),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SchoolClass &&
          id == other.id &&
          name == other.name &&
          subject == other.subject &&
          schoolYear == other.schoolYear &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt &&
          syncStatus == other.syncStatus;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    subject,
    schoolYear,
    createdAt,
    updatedAt,
    syncStatus,
  );

  @override
  String toString() => 'SchoolClass($id, $name)';
}
