import 'dart:convert';

import '../omr/omr_models.dart';

/// Four corner points (`[TL, TR, BR, BL]`) in normalized `[0..1]` image space.
class CalibratedColumnQuad {
  const CalibratedColumnQuad({required this.corners});

  final List<Point2D> corners;

  Map<String, dynamic> toJson() => {
    'corners': [
      for (final p in corners) {'x': p.x, 'y': p.y},
    ],
  };

  factory CalibratedColumnQuad.fromJson(Map<String, dynamic> json) {
    final raw = json['corners'] as List<dynamic>;
    if (raw.length != 4) {
      throw const FormatException('Calibrated column must have 4 corners.');
    }
    final corners = raw.map((e) {
      final map = e as Map<String, dynamic>;
      final x = (map['x'] as num).toDouble();
      final y = (map['y'] as num).toDouble();
      if (!x.isFinite || !y.isFinite || x < 0.0 || x > 1.0 || y < 0.0 || y > 1.0) {
        throw const FormatException('Calibrated corner out of normalized [0,1] bounds.');
      }
      return Point2D(x, y);
    }).toList();
    return CalibratedColumnQuad(corners: corners);
  }
}

/// Reusable per-exam calibration layout for pre-printed bubble sheets without borders.
class GridCalibrationSpec {
  const GridCalibrationSpec({
    required this.columns,
    required this.rowsPerColumn,
    required this.choiceCount,
  });

  final List<CalibratedColumnQuad> columns;
  final int rowsPerColumn;
  final int choiceCount;

  String toJsonString() => jsonEncode({
    'rowsPerColumn': rowsPerColumn,
    'choiceCount': choiceCount,
    'columns': [for (final c in columns) c.toJson()],
  });

  static GridCalibrationSpec? tryParse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final rowsPerColumn = (map['rowsPerColumn'] as num).toInt();
      final choiceCount = (map['choiceCount'] as num).toInt();
      if (rowsPerColumn < 1 || rowsPerColumn > 100) return null;
      if (choiceCount != 4 && choiceCount != 5) return null;

      final cols = (map['columns'] as List<dynamic>)
          .map((e) => CalibratedColumnQuad.fromJson(e as Map<String, dynamic>))
          .toList();
      if (cols.isEmpty) return null;
      return GridCalibrationSpec(
        columns: cols,
        rowsPerColumn: rowsPerColumn,
        choiceCount: choiceCount,
      );
    } on Object catch (_) {
      return null;
    }
  }
}
