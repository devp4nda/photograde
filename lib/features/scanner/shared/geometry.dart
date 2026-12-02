import 'dart:math' as math;

import '../models/scan_models.dart';

/// Fitted 1D line `dep = slope * indep + intercept`.
class Line2D {
  const Line2D({required this.slope, required this.intercept});

  final double slope;
  final double intercept;

  double eval(double indep) => slope * indep + intercept;
}

/// Immutable quadrilateral ordered `[TL, TR, BR, BL]`.
class Quad2D {
  Quad2D(List<Point2D> corners)
    : corners = List<Point2D>.unmodifiable(corners) {
    if (this.corners.length != 4) {
      throw ArgumentError('Quad2D requires exactly 4 corners');
    }
  }

  final List<Point2D> corners;

  Point2D get tl => corners[0];
  Point2D get tr => corners[1];
  Point2D get br => corners[2];
  Point2D get bl => corners[3];

  double get topWidth => tl.distanceTo(tr);
  double get bottomWidth => bl.distanceTo(br);
  double get leftHeight => tl.distanceTo(bl);
  double get rightHeight => tr.distanceTo(br);

  double get avgWidth => (topWidth + bottomWidth) / 2.0;
  double get avgHeight => (leftHeight + rightHeight) / 2.0;

  double get widthBalance => bottomWidth > 1.0 ? topWidth / bottomWidth : 0.0;
  double get heightBalance => rightHeight > 1.0 ? leftHeight / rightHeight : 0.0;

  double get topY => (tl.y + tr.y) / 2.0;
  double get bottomY => (br.y + bl.y) / 2.0;
  double get centerX => (tl.x + tr.x + br.x + bl.x) / 4.0;
  double get centerY => (tl.y + tr.y + br.y + bl.y) / 4.0;
  Point2D get center => Point2D(centerX, centerY);

  ({double minX, double maxX, double minY, double maxY}) get boundingBox => (
    minX: math.min(math.min(tl.x, tr.x), math.min(br.x, bl.x)),
    maxX: math.max(math.max(tl.x, tr.x), math.max(br.x, bl.x)),
    minY: math.min(math.min(tl.y, tr.y), math.min(br.y, bl.y)),
    maxY: math.max(math.max(tl.y, tr.y), math.max(br.y, bl.y)),
  );

  /// True when the 4 ordered vertices form a strictly non-degenerate convex quad.
  bool get isConvex {
    var positive = 0;
    var negative = 0;
    for (var i = 0; i < 4; i++) {
      final a = corners[i];
      final b = corners[(i + 1) % 4];
      final c = corners[(i + 2) % 4];
      final cross = (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x);
      if (!cross.isFinite || cross.abs() <= 1e-6) {
        return false;
      }
      if (cross > 0) {
        positive++;
      } else {
        negative++;
      }
    }
    return positive == 4 || negative == 4;
  }
}

/// 2-pass residual-trimmed ordinary least-squares 1D line fitter (`dep = slope * indep + intercept`).
Line2D? fitRobustLine1D(List<({double indep, double dep})> samples) {
  if (samples.length < 6) return null;

  Line2D? fitOls(List<({double indep, double dep})> list) {
    if (list.length < 4) return null;
    var sumIndep = 0.0;
    var sumDep = 0.0;
    var sumII = 0.0;
    var sumID = 0.0;
    for (final s in list) {
      sumIndep += s.indep;
      sumDep += s.dep;
      sumII += s.indep * s.indep;
      sumID += s.indep * s.dep;
    }
    final n = list.length.toDouble();
    final denom = n * sumII - sumIndep * sumIndep;
    if (denom.abs() < 1e-6) {
      return Line2D(slope: 0.0, intercept: sumDep / n);
    }
    final slope = (n * sumID - sumIndep * sumDep) / denom;
    final intercept = (sumDep - slope * sumIndep) / n;
    return Line2D(slope: slope, intercept: intercept);
  }

  final pass1 = fitOls(samples);
  if (pass1 == null) return null;

  final residuals =
      samples.map((s) => (s.dep - pass1.eval(s.indep)).abs()).toList()..sort();
  final med = residuals[residuals.length ~/ 2];
  final cutoff = math.max(2.5, med * 2.5);
  final inliers = samples
      .where((s) => (s.dep - pass1.eval(s.indep)).abs() <= cutoff)
      .toList();
  return fitOls(inliers) ?? pass1;
}

/// Fits a horizontal-ish edge line `y = slope * x + intercept`.
Line2D? fitRobustHorizontalLine(List<Point2D> pts) {
  return fitRobustLine1D([
    for (final p in pts) (indep: p.x, dep: p.y),
  ]);
}

/// Fits a vertical-ish edge line `x = slope * y + intercept`.
Line2D? fitRobustVerticalLine(List<Point2D> pts) {
  return fitRobustLine1D([
    for (final p in pts) (indep: p.y, dep: p.x),
  ]);
}

/// Intersects `x = vLine.slope * y + vLine.intercept` with `y = hLine.slope * x + hLine.intercept`.
Point2D? intersectVerticalHorizontal(Line2D vLine, Line2D hLine) {
  final denom = 1.0 - vLine.slope * hLine.slope;
  if (denom.abs() < 1e-6) return null;
  final y = (hLine.slope * vLine.intercept + hLine.intercept) / denom;
  final x = vLine.eval(y);
  return Point2D(x, y);
}
