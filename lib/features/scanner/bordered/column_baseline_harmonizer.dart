import 'dart:math' as math;

import '../models/scan_models.dart';
import '../shared/geometry.dart';
import '../shared/luminance_image.dart';

/// Detected rectangular column border quad in working luminance pixel coordinates.
class DetectedColumnBox {
  DetectedColumnBox({
    required List<Point2D> corners,
    required this.minX,
    required this.maxX,
    required this.minY,
    required this.maxY,
  }) : quad = Quad2D(corners);

  final Quad2D quad;
  final int minX;
  final int maxX;
  final int minY;
  final int maxY;

  List<Point2D> get corners => quad.corners;
  double get avgWidth => quad.avgWidth;
  double get avgHeight => quad.avgHeight;
  double get centerX => quad.centerX;
  double get topY => quad.topY;
  double get bottomY => quad.bottomY;
}

/// Quad corner refinement, cross-column baseline repair, and glare-gap column recovery.
abstract final class ColumnBaselineHarmonizer {
  /// Fits all 4 tilted borders directly from the connected component's raw border pixels
  /// using 2-pass residual-trimmed least squares (works cleanly up to ±20° rotation).
  static List<Point2D> fitQuadFromComponentPixels({
    required List<int> compPixels,
    required int w,
    required List<Point2D> roughCorners,
  }) {
    if (compPixels.length < 40) return roughCorners;

    final roughQuad = Quad2D(roughCorners);
    final tl = roughQuad.tl;
    final tr = roughQuad.tr;
    final br = roughQuad.br;
    final bl = roughQuad.bl;

    final approxW = roughQuad.avgWidth;
    final approxH = roughQuad.avgHeight;
    final maxDist = math.max(7.0, math.min(approxW, approxH) * 0.065);

    final topPts = <Point2D>[];
    final rightPts = <Point2D>[];
    final bottomPts = <Point2D>[];
    final leftPts = <Point2D>[];

    ({double t, double dist}) projToSeg(Point2D p, Point2D a, Point2D b) {
      final dx = b.x - a.x;
      final dy = b.y - a.y;
      final len2 = dx * dx + dy * dy;
      if (len2 < 1e-6) return (t: -1.0, dist: double.infinity);
      final t = ((p.x - a.x) * dx + (p.y - a.y) * dy) / len2;
      final cross = ((p.x - a.x) * dy - (p.y - a.y) * dx).abs();
      return (t: t, dist: cross / math.sqrt(len2));
    }

    final step = math.max(1, compPixels.length ~/ 2200);
    for (var i = 0; i < compPixels.length; i += step) {
      final idx = compPixels[i];
      final pt = Point2D((idx % w).toDouble(), (idx ~/ w).toDouble());

      final pTop = projToSeg(pt, tl, tr);
      final pRight = projToSeg(pt, tr, br);
      final pBottom = projToSeg(pt, br, bl);
      final pLeft = projToSeg(pt, bl, tl);

      var bestEdge = -1;
      var bestDist = maxDist;

      if (pTop.t >= 0.06 && pTop.t <= 0.94 && pTop.dist < bestDist) {
        bestDist = pTop.dist;
        bestEdge = 0;
      }
      if (pRight.t >= 0.05 && pRight.t <= 0.95 && pRight.dist < bestDist) {
        bestDist = pRight.dist;
        bestEdge = 1;
      }
      if (pBottom.t >= 0.06 && pBottom.t <= 0.94 && pBottom.dist < bestDist) {
        bestDist = pBottom.dist;
        bestEdge = 2;
      }
      if (pLeft.t >= 0.05 && pLeft.t <= 0.95 && pLeft.dist < bestDist) {
        bestDist = pLeft.dist;
        bestEdge = 3;
      }

      switch (bestEdge) {
        case 0:
          topPts.add(pt);
        case 1:
          rightPts.add(pt);
        case 2:
          bottomPts.add(pt);
        case 3:
          leftPts.add(pt);
      }
    }

    final topLine = fitRobustHorizontalLine(topPts);
    final bottomLine = fitRobustHorizontalLine(bottomPts);
    final leftLine = fitRobustVerticalLine(leftPts);
    final rightLine = fitRobustVerticalLine(rightPts);

    if (topLine == null ||
        bottomLine == null ||
        leftLine == null ||
        rightLine == null) {
      return roughCorners;
    }

    final nTl = intersectVerticalHorizontal(leftLine, topLine);
    final nTr = intersectVerticalHorizontal(rightLine, topLine);
    final nBr = intersectVerticalHorizontal(rightLine, bottomLine);
    final nBl = intersectVerticalHorizontal(leftLine, bottomLine);
    if (nTl == null || nTr == null || nBr == null || nBl == null) {
      return roughCorners;
    }

    final maxShift = math.max(20.0, approxW * 0.25);
    final refined = [nTl, nTr, nBr, nBl];
    for (var i = 0; i < 4; i++) {
      if (refined[i].distanceTo(roughCorners[i]) > maxShift) {
        return roughCorners;
      }
    }
    return refined;
  }

  /// Enforces a shared top and bottom baseline across all detected columns so a
  /// glare-broken top/bottom edge on 1 or 2 columns can never shift rows down.
  static List<DetectedColumnBox> harmonizeColumnBaselines({
    required List<DetectedColumnBox> boxes,
    required LuminanceImage image,
  }) {
    if (boxes.length < 2) return boxes;

    final w = image.width;
    final h = image.height;

    final vSlopes = <double>[];
    for (final b in boxes) {
      final dyL = b.corners[3].y - b.corners[0].y;
      final dyR = b.corners[2].y - b.corners[1].y;
      if (dyL.abs() > 20) vSlopes.add((b.corners[3].x - b.corners[0].x) / dyL);
      if (dyR.abs() > 20) vSlopes.add((b.corners[2].x - b.corners[1].x) / dyR);
    }
    vSlopes.sort();
    final medVSlope = vSlopes.isEmpty ? 0.0 : vSlopes[vSlopes.length ~/ 2];
    final sheetHSlope = -medVSlope;

    final maxH = boxes.map((b) => b.avgHeight).reduce(math.max);
    final fullBoxes = boxes.where((b) => b.avgHeight >= maxH * 0.94).toList();
    if (fullBoxes.isEmpty) return boxes;

    Line2D fitSharedBaseline(List<DetectedColumnBox> refs, bool isTop) {
      final pts = <Point2D>[];
      for (final r in refs) {
        if (isTop) {
          pts.add(r.corners[0]);
          pts.add(r.corners[1]);
        } else {
          pts.add(r.corners[3]);
          pts.add(r.corners[2]);
        }
      }
      if (refs.length >= 2) {
        final fitted = fitRobustHorizontalLine(pts);
        if (fitted != null && (fitted.slope - sheetHSlope).abs() <= 0.12) {
          return fitted;
        }
      }
      final avgX = pts.map((p) => p.x).reduce((a, b) => a + b) / pts.length;
      final avgY = pts.map((p) => p.y).reduce((a, b) => a + b) / pts.length;
      return Line2D(slope: sheetHSlope, intercept: avgY - sheetHSlope * avgX);
    }

    final topBase = fitSharedBaseline(fullBoxes, true);
    final botBase = fitSharedBaseline(fullBoxes, false);

    Point2D extendEdgeToLine(Point2D pTop, Point2D pBot, Line2D hLine) {
      final dy = pBot.y - pTop.y;
      final mV = dy.abs() > 1e-4 ? (pBot.x - pTop.x) / dy : medVSlope;
      final bV = pTop.x - mV * pTop.y;
      final pt = intersectVerticalHorizontal(
        Line2D(slope: mV, intercept: bV),
        hLine,
      );
      if (pt == null) return pTop;
      return Point2D(
        pt.x.clamp(0.0, (w - 1).toDouble()),
        pt.y.clamp(0.0, (h - 1).toDouble()),
      );
    }

    bool stripHasPrintedContent(double x0, double x1, double y0, double y1) {
      final ix0 = x0.round().clamp(0, w - 1);
      final ix1 = x1.round().clamp(0, w - 1);
      final iy0 = y0.round().clamp(0, h - 1);
      final iy1 = y1.round().clamp(0, h - 1);
      if (ix1 - ix0 < 10 || iy1 - iy0 < 6) return false;
      final sampled = image.sampleRectPercentiles(
        x0: ix0,
        y0: iy0,
        x1: ix1,
        y1: iy1,
        stepX: (ix1 - ix0) ~/ 20,
        stepY: (iy1 - iy0) ~/ 12,
      );
      return sampled.sampleCount >= 12 && (sampled.p85 - sampled.p15) >= 18;
    }

    final repaired = <DetectedColumnBox>[];
    for (final box in boxes) {
      var tl = box.corners[0];
      var tr = box.corners[1];
      var br = box.corners[2];
      var bl = box.corners[3];

      final curH = box.avgHeight;
      if (curH < maxH * 0.96) {
        final expectedTopY = topBase.eval(box.centerX);
        final expectedBotY = botBase.eval(box.centerX);

        if (box.topY - expectedTopY > maxH * 0.025) {
          final candTl = extendEdgeToLine(tl, bl, topBase);
          final candTr = extendEdgeToLine(tr, br, topBase);
          final hasInk = stripHasPrintedContent(
            candTl.x + (candTr.x - candTl.x) * 0.22,
            candTl.x + (candTr.x - candTl.x) * 0.90,
            expectedTopY + 3,
            box.topY - 2,
          );
          if (hasInk) {
            tl = candTl;
            tr = candTr;
          }
        }

        if (expectedBotY - box.bottomY > maxH * 0.025) {
          final candBl = extendEdgeToLine(tl, bl, botBase);
          final candBr = extendEdgeToLine(tr, br, botBase);
          final hasInk = stripHasPrintedContent(
            candBl.x + (candBr.x - candBl.x) * 0.22,
            candBl.x + (candBr.x - candBl.x) * 0.90,
            box.bottomY + 2,
            expectedBotY - 3,
          );
          if (hasInk) {
            bl = candBl;
            br = candBr;
          }
        }
      }

      final bounds = Quad2D([tl, tr, br, bl]).boundingBox;
      repaired.add(
        DetectedColumnBox(
          corners: [tl, tr, br, bl],
          minX: bounds.minX.round().clamp(0, w - 1),
          maxX: bounds.maxX.round().clamp(0, w - 1),
          minY: bounds.minY.round().clamp(0, h - 1),
          maxY: bounds.maxY.round().clamp(0, h - 1),
        ),
      );
    }

    return repaired;
  }

  /// Infers a missing bordered column (e.g. broken by severe glare or tear) from
  /// the regular pitch of at least 2 cleanly detected columns.
  static List<DetectedColumnBox> recoverMissingColumnsBySpacing({
    required List<DetectedColumnBox> boxes,
    required LuminanceImage image,
    required int neededColumns,
  }) {
    final w = image.width;
    final h = image.height;

    final sorted = List<DetectedColumnBox>.from(boxes)
      ..sort((a, b) => a.centerX.compareTo(b.centerX));
    final refW =
        sorted.map((b) => b.avgWidth).reduce((a, b) => a + b) / sorted.length;
    final refH =
        sorted.map((b) => b.avgHeight).reduce((a, b) => a + b) / sorted.length;

    final pitches = <double>[];
    for (var i = 0; i + 1 < sorted.length; i++) {
      final dx = sorted[i + 1].centerX - sorted[i].centerX;
      if (dx > refW * 1.95 && dx < refW * 3.1) {
        pitches.add(dx / 2.0);
      } else if (dx >= refW * 1.02 && dx <= refW * 1.95) {
        pitches.add(dx);
      }
    }
    if (pitches.isEmpty) return sorted;
    pitches.sort();
    final pitchX = pitches[pitches.length ~/ 2];

    final dxSpan = sorted.last.centerX - sorted.first.centerX;
    final slopeY = dxSpan > 20
        ? (sorted.last.topY - sorted.first.topY) / dxSpan
        : 0.0;

    bool hasPrintedBubbles(DetectedColumnBox cand) {
      final ix0 = (cand.minX + refW * 0.22).round().clamp(0, w - 1);
      final ix1 = (cand.maxX - refW * 0.08).round().clamp(0, w - 1);
      final iy0 = (cand.minY + refH * 0.08).round().clamp(0, h - 1);
      final iy1 = (cand.maxY - refH * 0.08).round().clamp(0, h - 1);
      if (ix1 - ix0 < 12 || iy1 - iy0 < 20) return false;
      final sampled = image.sampleRectPercentiles(
        x0: ix0,
        y0: iy0,
        x1: ix1,
        y1: iy1,
        stepX: (ix1 - ix0) ~/ 18,
        stepY: (iy1 - iy0) ~/ 30,
      );
      return sampled.sampleCount >= 30 && (sampled.p85 - sampled.p15) >= 22;
    }

    DetectedColumnBox? shiftBox(DetectedColumnBox base, double dx) {
      final dy = dx * slopeY;
      final shifted = base.corners
          .map((p) => Point2D(p.x + dx, p.y + dy))
          .toList();
      final bounds = Quad2D(shifted).boundingBox;
      if (bounds.minX < -refW * 0.05 ||
          bounds.maxX > w - 1 + refW * 0.05 ||
          bounds.minY < 0 ||
          bounds.maxY > h - 1) {
        return null;
      }
      final clamped = shifted
          .map(
            (p) => Point2D(
              p.x.clamp(0.0, (w - 1).toDouble()),
              p.y.clamp(0.0, (h - 1).toDouble()),
            ),
          )
          .toList();
      final cand = DetectedColumnBox(
        corners: clamped,
        minX: bounds.minX.round().clamp(0, w - 1),
        maxX: bounds.maxX.round().clamp(0, w - 1),
        minY: bounds.minY.round().clamp(0, h - 1),
        maxY: bounds.maxY.round().clamp(0, h - 1),
      );
      return hasPrintedBubbles(cand) ? cand : null;
    }

    final result = List<DetectedColumnBox>.from(sorted);

    for (var i = 0; i + 1 < sorted.length && result.length < neededColumns; i++) {
      final gap = sorted[i + 1].centerX - sorted[i].centerX;
      if (gap > pitchX * 1.65 && gap < pitchX * 2.45) {
        final mid = shiftBox(sorted[i], gap / 2.0);
        if (mid != null) result.add(mid);
      }
    }

    result.sort((a, b) => a.centerX.compareTo(b.centerX));
    if (result.length < neededColumns) {
      final rightCand = shiftBox(result.last, pitchX);
      if (rightCand != null) result.add(rightCand);
    }
    if (result.length < neededColumns) {
      final leftCand = shiftBox(result.first, -pitchX);
      if (leftCand != null) result.add(leftCand);
    }

    result.sort((a, b) => a.centerX.compareTo(b.centerX));
    return result;
  }
}
