T _enumBy<T>(
  List<T> values,
  String? raw,
  String Function(T) keyOf,
  T fallback,
) {
  for (final v in values) {
    if (keyOf(v) == raw) return v;
  }
  return fallback;
}

/// Supported multiple-choice options in PhotoGrade (A–D or A–E).
enum AnswerChoice {
  a('A'),
  b('B'),
  c('C'),
  d('D'),
  e('E');

  const AnswerChoice(this.label);

  final String label;

  /// Human-readable range label (`A–D` or `A–E`) for [choiceCount].
  static String rangeLabel(int choiceCount) =>
      choiceCount.clamp(4, 5) == 4 ? 'A–D' : 'A–E';

  /// Returns active choices for an exam (`4` => A–D, `5` => A–E).
  static List<AnswerChoice> forCount(int choiceCount) {
    final count = choiceCount.clamp(4, 5);
    return AnswerChoice.values.sublist(0, count);
  }

  /// Parses `'A'`..`'E'` (case-insensitive, trimmed) respecting [maxChoices].
  static AnswerChoice? tryParse(String? raw, {int maxChoices = 5}) {
    if (raw == null) return null;
    final cleaned = raw.trim().toUpperCase();
    final parsed = switch (cleaned) {
      'A' => AnswerChoice.a,
      'B' => AnswerChoice.b,
      'C' => AnswerChoice.c,
      'D' => AnswerChoice.d,
      'E' => AnswerChoice.e,
      _ => null,
    };
    if (parsed == null) return null;
    if (parsed.index >= maxChoices.clamp(4, 5)) return null;
    return parsed;
  }
}

/// Sheet scanning mode configured on an exam.
enum SheetMode {
  borderedColumns('bordered_columns', 'School Bordered Sheet'),
  omr('omr', 'PhotoGrade Printable OMR'),
  calibratedGrid('calibrated_grid', 'Custom Calibrated Grid'),
  freeSheetOcr('free_sheet', 'Free-Sheet Handwritten (OCR)');

  const SheetMode(this.dbValue, this.displayName);

  final String dbValue;
  final String displayName;

  static SheetMode fromDb(String? raw) =>
      _enumBy(SheetMode.values, raw, (m) => m.dbValue, SheetMode.borderedColumns);
}

/// Built-in printable OMR sheet template variants.
enum OmrTemplateType {
  items20('omr_20', 20, '20-Item Sheet (1 Column)', 1, 20),
  items50('omr_50', 50, '50-Item Sheet (2 Columns)', 2, 25),
  items100('omr_100', 100, '100-Item Sheet (4 Columns)', 4, 25);

  const OmrTemplateType(
    this.id,
    this.maxItems,
    this.displayName,
    this.columns,
    this.rowsPerColumn,
  );

  final String id;
  final int maxItems;
  final String displayName;
  final int columns;
  final int rowsPerColumn;

  static OmrTemplateType fromId(String? raw) =>
      _enumBy(OmrTemplateType.values, raw, (t) => t.id, OmrTemplateType.items20);

  /// Picks the smallest template that fits [itemCount].
  static OmrTemplateType bestFitForCount(int itemCount) {
    if (itemCount <= 20) return OmrTemplateType.items20;
    if (itemCount <= 50) return OmrTemplateType.items50;
    return OmrTemplateType.items100;
  }
}

/// Optical scan status of an individual question response.
enum ResponseStatus {
  detected('detected', 'Detected'),
  blank('blank', 'Blank'),
  multiple('multiple', 'Multiple Marks'),
  erasureDetected('erasure_detected', 'Erasure / Cross-Out'),
  lowConfidence('low_confidence', 'Needs Review');

  const ResponseStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  bool get needsReview => this != ResponseStatus.detected;

  static ResponseStatus fromDb(String? raw) => _enumBy(
    ResponseStatus.values,
    raw,
    (s) => s.dbValue,
    ResponseStatus.lowConfidence,
  );
}

/// Offline export output formats.
enum ExportFormat {
  csv('csv', 'CSV (.csv)'),
  xlsx('xlsx', 'Excel (.xlsx)'),
  pdf('pdf', 'PDF Report (.pdf)');

  const ExportFormat(this.extension, this.label);

  final String extension;
  final String label;

  static ExportFormat fromDb(String? raw) =>
      _enumBy(ExportFormat.values, raw?.toLowerCase().trim(), (f) => f.extension, ExportFormat.xlsx);
}

/// Sync state reserved for v2 online synchronization.
enum SyncStatus {
  localOnly('local_only'),
  pending('pending'),
  synced('synced');

  const SyncStatus(this.dbValue);

  final String dbValue;

  static SyncStatus fromDb(String? raw) =>
      _enumBy(SyncStatus.values, raw, (s) => s.dbValue, SyncStatus.localOnly);
}
