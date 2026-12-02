import 'db_codec.dart';
import 'enums.dart';

class Exam {
  const Exam({
    required this.id,
    required this.classId,
    required this.title,
    required this.totalItems,
    required this.sheetMode,
    required this.omrTemplateType,
    required this.passingPercent,
    required this.defaultPoints,
    required this.examDate,
    required this.updatedAt,
    this.choiceCount = 5,
    this.maxAllowedErasures = 0,
    this.sheetColumns = 3,
    this.rowsPerColumn = 20,
    this.calibrationJson,
    this.syncStatus = SyncStatus.localOnly,
  });

  final String id;
  final String classId;
  final String title;
  final int totalItems;
  final SheetMode sheetMode;
  final OmrTemplateType omrTemplateType;
  final double passingPercent;
  final double defaultPoints;
  final DateTime examDate;
  final DateTime updatedAt;

  /// Number of answer choices per item (`4` = A–D, `5` = A–E).
  final int choiceCount;

  /// Max allowed erasures/cross-outs per paper.
  /// `0` = strict (no erasures allowed), `N` = allow up to N, `null` = unlimited.
  final int? maxAllowedErasures;

  /// Column count & rows per column for bordered-column / calibrated sheets.
  final int sheetColumns;
  final int rowsPerColumn;
  final String? calibrationJson;

  final SyncStatus syncStatus;

  String get choiceRangeLabel => AnswerChoice.rangeLabel(choiceCount);

  String get sheetSummaryLabel => switch (sheetMode) {
    SheetMode.omr => omrTemplateType.displayName,
    SheetMode.borderedColumns =>
      '${sheetMode.displayName} • $sheetColumns×$rowsPerColumn',
    SheetMode.calibratedGrid || SheetMode.freeSheetOcr => sheetMode.displayName,
  };

  String get erasurePolicyLabel {
    if (maxAllowedErasures == null) return 'Unlimited erasures';
    if (maxAllowedErasures == 0) return 'No erasures allowed';
    return 'Up to $maxAllowedErasures erasure${maxAllowedErasures == 1 ? '' : 's'} allowed';
  }

  Exam copyWith({
    String? id,
    String? classId,
    String? title,
    int? totalItems,
    SheetMode? sheetMode,
    OmrTemplateType? omrTemplateType,
    double? passingPercent,
    double? defaultPoints,
    DateTime? examDate,
    DateTime? updatedAt,
    int? choiceCount,
    int? maxAllowedErasures,
    bool clearMaxAllowedErasures = false,
    int? sheetColumns,
    int? rowsPerColumn,
    String? calibrationJson,
    bool clearCalibrationJson = false,
    SyncStatus? syncStatus,
  }) {
    return Exam(
      id: id ?? this.id,
      classId: classId ?? this.classId,
      title: title ?? this.title,
      totalItems: totalItems ?? this.totalItems,
      sheetMode: sheetMode ?? this.sheetMode,
      omrTemplateType: omrTemplateType ?? this.omrTemplateType,
      passingPercent: passingPercent ?? this.passingPercent,
      defaultPoints: defaultPoints ?? this.defaultPoints,
      examDate: examDate ?? this.examDate,
      updatedAt: updatedAt ?? this.updatedAt,
      choiceCount: choiceCount ?? this.choiceCount,
      maxAllowedErasures: clearMaxAllowedErasures
          ? null
          : (maxAllowedErasures ?? this.maxAllowedErasures),
      sheetColumns: sheetColumns ?? this.sheetColumns,
      rowsPerColumn: rowsPerColumn ?? this.rowsPerColumn,
      calibrationJson: clearCalibrationJson
          ? null
          : (calibrationJson ?? this.calibrationJson),
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'class_id': classId,
    'title': title,
    'total_items': totalItems,
    'sheet_mode': sheetMode.dbValue,
    'omr_template_id': omrTemplateType.id,
    'passing_percent': passingPercent,
    'default_points': defaultPoints,
    'exam_date': DbCodec.encodeUtc(examDate),
    'updated_at': DbCodec.encodeUtc(updatedAt),
    'choice_count': choiceCount,
    'max_allowed_erasures': maxAllowedErasures,
    'sheet_columns': sheetColumns,
    'rows_per_column': rowsPerColumn,
    'calibration_json': calibrationJson,
    'sync_status': syncStatus.dbValue,
  };

  factory Exam.fromMap(Map<String, Object?> map) => Exam(
    id: map['id']! as String,
    classId: map['class_id']! as String,
    title: map['title']! as String,
    totalItems: (map['total_items']! as num).toInt(),
    sheetMode: SheetMode.fromDb(map['sheet_mode'] as String?),
    omrTemplateType: OmrTemplateType.fromId(map['omr_template_id'] as String?),
    passingPercent: (map['passing_percent']! as num).toDouble(),
    defaultPoints: (map['default_points'] as num?)?.toDouble() ?? 1.0,
    examDate: DbCodec.decodeLocal(map['exam_date']),
    updatedAt: DbCodec.decodeLocal(map['updated_at']),
    choiceCount: (map['choice_count'] as num?)?.toInt() ?? 5,
    maxAllowedErasures: (map['max_allowed_erasures'] as num?)?.toInt(),
    sheetColumns: (map['sheet_columns'] as num?)?.toInt() ?? 3,
    rowsPerColumn: (map['rows_per_column'] as num?)?.toInt() ?? 20,
    calibrationJson: map['calibration_json'] as String?,
    syncStatus: SyncStatus.fromDb(map['sync_status'] as String?),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Exam &&
          id == other.id &&
          classId == other.classId &&
          title == other.title &&
          totalItems == other.totalItems &&
          sheetMode == other.sheetMode &&
          omrTemplateType == other.omrTemplateType &&
          passingPercent == other.passingPercent &&
          defaultPoints == other.defaultPoints &&
          examDate == other.examDate &&
          updatedAt == other.updatedAt &&
          choiceCount == other.choiceCount &&
          maxAllowedErasures == other.maxAllowedErasures &&
          sheetColumns == other.sheetColumns &&
          rowsPerColumn == other.rowsPerColumn &&
          calibrationJson == other.calibrationJson &&
          syncStatus == other.syncStatus;

  @override
  int get hashCode => Object.hash(
    id,
    classId,
    title,
    totalItems,
    sheetMode,
    omrTemplateType,
    passingPercent,
    defaultPoints,
    examDate,
    updatedAt,
    choiceCount,
    maxAllowedErasures,
    sheetColumns,
    rowsPerColumn,
    calibrationJson,
    syncStatus,
  );

  @override
  String toString() => 'Exam($id, $title)';
}
