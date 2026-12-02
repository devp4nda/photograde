import 'dart:math' as math;

import '../../../core/models/enums.dart';

class Point2D {
  const Point2D(this.x, this.y);

  final double x;
  final double y;

  double distanceSquaredTo(Point2D other) {
    final dx = x - other.x;
    final dy = y - other.y;
    return dx * dx + dy * dy;
  }

  double distanceTo(Point2D other) => math.sqrt(distanceSquaredTo(other));

  /// Maps normalized `[0..1]^2` coordinates back from a CW-rotated image (`0`, `90`, `180`, `270`).
  Point2D unrotateNormalized(int rotationCw) {
    return switch (rotationCw) {
      90 => Point2D(y, 1.0 - x),
      180 => Point2D(1.0 - x, 1.0 - y),
      270 => Point2D(1.0 - y, x),
      _ => this,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Point2D && x == other.x && y == other.y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'Point2D($x, $y)';
}

class DetectedOmrItem {
  const DetectedOmrItem({
    required this.questionNumber,
    required this.detectedChoice,
    required this.status,
    required this.confidence,
    required this.fillScores,
    required this.bubbleCenters,
    this.hasErasure = false,
    this.crossOutScores = const {},
  });

  final int questionNumber;
  final AnswerChoice? detectedChoice;
  final ResponseStatus status;
  final double confidence;
  final Map<AnswerChoice, double> fillScores;

  /// Normalized `[0..1]` positions on the processed image for UI overlay markers.
  final Map<AnswerChoice, Point2D> bubbleCenters;

  /// True when multiple marks, smudged erasures, or X cross-outs were detected.
  final bool hasErasure;

  /// Outer-diagonal stroke density per choice (`0..1`) indicating possible X cross-out.
  final Map<AnswerChoice, double> crossOutScores;
}

class OmrScanResult {
  const OmrScanResult({
    this.templateType,
    required this.items,
    this.fiducialCornersNormalized = const [],
    required this.imageWidth,
    required this.imageHeight,
  });

  final OmrTemplateType? templateType;
  final List<DetectedOmrItem> items;

  /// `[TL, TR, BR, BL]` in normalized `[0..1]` image coordinates (or column bounds).
  final List<Point2D> fiducialCornersNormalized;
  final int imageWidth;
  final int imageHeight;
}

class OmrScanException implements Exception {
  const OmrScanException(this.message);

  final String message;

  @override
  String toString() => message;
}

class DegenerateHomographyException extends OmrScanException {
  const DegenerateHomographyException([
    super.message =
        'Corner markers appear collinear. Hold the camera parallel to the sheet and try again.',
  ]);
}
