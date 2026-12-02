import 'db_codec.dart';
import 'enums.dart';

class ExportRecord {
  const ExportRecord({
    required this.id,
    required this.examId,
    required this.format,
    required this.fileName,
    required this.filePath,
    required this.createdAt,
  });

  final String id;
  final String examId;
  final ExportFormat format;
  final String fileName;
  final String filePath;
  final DateTime createdAt;

  ExportRecord copyWith({
    String? id,
    String? examId,
    ExportFormat? format,
    String? fileName,
    String? filePath,
    DateTime? createdAt,
  }) {
    return ExportRecord(
      id: id ?? this.id,
      examId: examId ?? this.examId,
      format: format ?? this.format,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'exam_id': examId,
    'format': format.extension,
    'file_name': fileName,
    'file_path': filePath,
    'created_at': DbCodec.encodeUtc(createdAt),
  };

  factory ExportRecord.fromMap(Map<String, Object?> map) => ExportRecord(
    id: map['id']! as String,
    examId: map['exam_id']! as String,
    format: ExportFormat.fromDb(map['format'] as String?),
    fileName: map['file_name']! as String,
    filePath: map['file_path']! as String,
    createdAt: DbCodec.decodeLocal(map['created_at']),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExportRecord &&
          id == other.id &&
          examId == other.examId &&
          format == other.format &&
          fileName == other.fileName &&
          filePath == other.filePath &&
          createdAt == other.createdAt;

  @override
  int get hashCode =>
      Object.hash(id, examId, format, fileName, filePath, createdAt);

  @override
  String toString() => 'ExportRecord($id, ${format.extension}, $fileName)';
}
