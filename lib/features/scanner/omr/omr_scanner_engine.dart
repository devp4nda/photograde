import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../../core/models/enums.dart';
import '../../omr_templates/omr_template_spec.dart';
import '../shared/connected_components.dart';
import '../shared/geometry.dart';
import '../shared/integral_image.dart';
import '../shared/luminance_image.dart';
import 'homography.dart';
import 'omr_models.dart';

class _FiducialCandidate {
  const _FiducialCandidate({
    required this.center,
    required this.area,
    required this.score,
  });

  final Point2D center;
  final int area;
  final double score;
}

/// Pure-Dart offline OMR vision engine using integral adaptive thresholding,
/// 4-corner fiducial detection, projective homography, and local bubble density.
class OmrScannerEngine {
  static Future<OmrScanResult> scanBytes({
    required Uint8List imageBytes,
    required OmrTemplateType templateType,
    required int totalItems,
    int choiceCount = 4,
  }) {
    return Isolate.run(
      () => scanBytesSync(
        imageBytes: imageBytes,
        templateType: templateType,
        totalItems: totalItems,
        choiceCount: choiceCount,
      ),
    );
  }

  static OmrScanResult scanBytesSync({
    required Uint8List imageBytes,
    required OmrTemplateType templateType,
    required int totalItems,
    int choiceCount = 4,
  }) {
    final prep = LuminanceImage.fromEncodedBytes(
      imageBytes,
      tooSmallMessage:
          'Image resolution is too low to grade accurately. Please retake the photo.',
    );
    return scanLuminance(
      prep,
      templateType: templateType,
      totalItems: totalItems,
      choiceCount: choiceCount,
    );
  }

  /// Scans an already-decoded upright [LuminanceImage] (shared with [SmartSheetScanner]).
  static OmrScanResult scanLuminance(
    LuminanceImage prep, {
    required OmrTemplateType templateType,
    required int totalItems,
    int choiceCount = 4,
  }) {
    if (totalItems < 1 || totalItems > templateType.maxItems) {
      throw OmrScanException(
        'Template ${templateType.displayName} supports 1–${templateType.maxItems} items '
        '($totalItems requested).',
      );
    }

    final lum = prep.lum;
    final w = prep.width;
    final h = prep.height;
    final spec = OmrTemplateSpec.forType(templateType, choiceCount: choiceCount);

    // 1. Integral image + local adaptive binary dark mask for fiducials
    final integral = IntegralImage.fromLuminance(lum, w, h);
    final adaptRadius = math.max(14, (math.min(w, h) * 0.032).round());
    final darkMask = integral.buildAdaptiveDarkMask(
      lum: lum,
      radius: adaptRadius,
      brightDelta: 20,
      normalDelta: 20,
      brightThreshold: -1,
      maxDarkLuminance: 175,
    );

    // 2. Locate the 4 corner fiducial squares in non-overlapping quadrant ROIs
    final minDim = math.min(w, h);
    final minFidSize = math.max(
      8,
      (minDim * spec.fiducialSizeRatio * 0.40).round(),
    );
    final maxFidSize = math.max(
      24,
      (minDim * spec.fiducialSizeRatio * 2.90).round(),
    );
    final leftMaxX = (w * 0.42).round();
    final rightMinX = (w * 0.58).round();
    final midY = (h * 0.55).round();

    final tl = _findFiducialInRegion(
      lum: lum,
      darkMask: darkMask,
      w: w,
      h: h,
      rx0: 0,
      ry0: 0,
      rx1: leftMaxX,
      ry1: midY - 1,
      minSize: minFidSize,
      maxSize: maxFidSize,
      cornerTarget: const Point2D(0, 0),
    );
    final tr = _findFiducialInRegion(
      lum: lum,
      darkMask: darkMask,
      w: w,
      h: h,
      rx0: rightMinX,
      ry0: 0,
      rx1: w - 1,
      ry1: midY - 1,
      minSize: minFidSize,
      maxSize: maxFidSize,
      cornerTarget: Point2D(w.toDouble(), 0),
    );
    final br = _findFiducialInRegion(
      lum: lum,
      darkMask: darkMask,
      w: w,
      h: h,
      rx0: rightMinX,
      ry0: midY,
      rx1: w - 1,
      ry1: h - 1,
      minSize: minFidSize,
      maxSize: maxFidSize,
      cornerTarget: Point2D(w.toDouble(), h.toDouble()),
    );
    final bl = _findFiducialInRegion(
      lum: lum,
      darkMask: darkMask,
      w: w,
      h: h,
      rx0: 0,
      ry0: midY,
      rx1: leftMaxX,
      ry1: h - 1,
      minSize: minFidSize,
      maxSize: maxFidSize,
      cornerTarget: Point2D(0, h.toDouble()),
    );

    if (tl == null || tr == null || br == null || bl == null) {
      throw const OmrScanException(
        'Could not detect all 4 black corner markers. Make sure the entire answer grid is visible, well-lit, and uncropped.',
      );
    }

    final corners = [tl.center, tr.center, br.center, bl.center];
    final frameQuad = Quad2D(corners);

    final validOrdering =
        tl.center.x < tr.center.x &&
        bl.center.x < br.center.x &&
        tl.center.y < bl.center.y &&
        tr.center.y < br.center.y &&
        frameQuad.isConvex;

    final avgW = frameQuad.avgWidth;
    final avgH = frameQuad.avgHeight;
    final topBottomRatio = frameQuad.widthBalance;
    final leftRightRatio = frameQuad.heightBalance;
    final frameAspect = avgH > 0 ? avgW / avgH : 0.0;

    final areas = [tl.area, tr.area, br.area, bl.area];
    final minArea = areas.reduce(math.min);
    final maxArea = areas.reduce(math.max);
    final areaRatio = minArea > 0 ? maxArea / minArea : double.infinity;

    final minAspect = spec.frameAspectRatio * 0.70;
    final maxAspect = spec.frameAspectRatio * 1.40;

    final validQuad =
        validOrdering &&
        avgW >= w * 0.42 &&
        avgH >= h * 0.38 &&
        topBottomRatio >= 0.72 &&
        topBottomRatio <= 1.38 &&
        leftRightRatio >= 0.72 &&
        leftRightRatio <= 1.38 &&
        frameAspect >= minAspect &&
        frameAspect <= maxAspect &&
        areaRatio <= 2.6;

    if (!validQuad) {
      throw const OmrScanException(
        'Detected marks did not form a valid PhotoGrade OMR corner frame. If you are scanning a bordered-column school sheet, switch Sheet Mode to "School Bordered Sheet".',
      );
    }

    final homography = ProjectiveHomography.fromUnitSquare(corners);

    // 3. Read bubble fill densities using OmrTemplateSpec
    final bubbles = spec.bubblesForItemCount(totalItems);
    final byQuestion = <int, List<OmrBubbleSpec>>{};
    for (final b in bubbles) {
      byQuestion.putIfAbsent(b.questionNumber, () => []).add(b);
    }

    final detectedItems = <DetectedOmrItem>[];
    final qNums = byQuestion.keys.toList()..sort();

    for (final q in qNums) {
      final qBubbles = byQuestion[q]!;
      final fillScores = <AnswerChoice, double>{};
      final bubbleCenters = <AnswerChoice, Point2D>{};

      for (final b in qBubbles) {
        final center = homography.transform(b.u, b.v);
        final edgeU = homography.transform(b.u + b.radiusU, b.v);
        final edgeV = homography.transform(b.u, b.v + b.radiusV);
        final rPx = (center.distanceTo(edgeU) + center.distanceTo(edgeV)) / 2.0;

        final fill = _measureBubbleFill(
          lum: lum,
          w: w,
          h: h,
          cx: center.x,
          cy: center.y,
          radiusPx: math.max(3.0, rPx),
        );
        fillScores[b.choice] = fill;
        bubbleCenters[b.choice] = Point2D(
          (center.x / w).clamp(0.0, 1.0),
          (center.y / h).clamp(0.0, 1.0),
        );
      }

      detectedItems.add(
        _classifyQuestion(
          questionNumber: q,
          fillScores: fillScores,
          bubbleCenters: bubbleCenters,
        ),
      );
    }

    return OmrScanResult(
      templateType: templateType,
      items: detectedItems,
      fiducialCornersNormalized: corners
          .map((c) => Point2D(c.x / w, c.y / h))
          .toList(),
      imageWidth: w,
      imageHeight: h,
    );
  }

  static _FiducialCandidate? _findFiducialInRegion({
    required Uint8List lum,
    required Uint8List darkMask,
    required int w,
    required int h,
    required int rx0,
    required int ry0,
    required int rx1,
    required int ry1,
    required int minSize,
    required int maxSize,
    required Point2D cornerTarget,
  }) {
    final minArea = minSize * minSize ~/ 2;
    final maxArea = maxSize * maxSize;
    final diag = math.sqrt((w * w + h * h).toDouble());
    final candidates = <_FiducialCandidate>[];

    ConnectedComponentsScanner.scanRoi(
      mask: darkMask,
      width: w,
      height: h,
      rx0: rx0,
      ry0: ry0,
      rx1: rx1,
      ry1: ry1,
      onComponent: (stats, _) {
        final count = stats.count;
        if (count < minArea || count > maxArea) return;
        final bw = stats.maxX - stats.minX + 1;
        final bh = stats.maxY - stats.minY + 1;
        if (bw < minSize || bh < minSize || bw > maxSize || bh > maxSize) {
          return;
        }

        final aspect = math.min(bw, bh) / math.max(bw, bh);
        if (aspect < 0.72) return;

        final solidity = count / (bw * bh);
        if (solidity < 0.82) return;

        final qzMargin = math.max(4, bw ~/ 3);
        var ringSum = 0;
        var ringCount = 0;
        final oX0 = math.max(0, stats.minX - qzMargin);
        final oX1 = math.min(w - 1, stats.maxX + qzMargin);
        final oY0 = math.max(0, stats.minY - qzMargin);
        final oY1 = math.min(h - 1, stats.maxY + qzMargin);

        for (var qy = oY0; qy <= oY1; qy += 2) {
          for (var qx = oX0; qx <= oX1; qx += 2) {
            final insideBox =
                qx >= stats.minX - 1 &&
                qx <= stats.maxX + 1 &&
                qy >= stats.minY - 1 &&
                qy <= stats.maxY + 1;
            if (!insideBox) {
              ringSum += lum[qy * w + qx];
              ringCount++;
            }
          }
        }

        var innerLumSum = 0;
        for (var iy = stats.minY; iy <= stats.maxY; iy++) {
          for (var ix = stats.minX; ix <= stats.maxX; ix++) {
            innerLumSum += lum[iy * w + ix];
          }
        }
        final innerMean = innerLumSum / (bw * bh);
        final ringMean = ringCount > 0 ? ringSum / ringCount : 255.0;

        if (ringMean - innerMean < 35) return;

        final center = Point2D(stats.sumX / count, stats.sumY / count);
        final distNorm = center.distanceTo(cornerTarget) / diag;

        final score = solidity * aspect * (1.15 - distNorm * 0.4);
        candidates.add(
          _FiducialCandidate(center: center, area: count, score: score),
        );
      },
    );

    if (candidates.isEmpty) return null;
    candidates.sort((a, b) => b.score.compareTo(a.score));
    return candidates.first;
  }

  static double _measureBubbleFill({
    required Uint8List lum,
    required int w,
    required int h,
    required double cx,
    required double cy,
    required double radiusPx,
  }) {
    final innerR = radiusPx * 0.65;
    final outerMinR = radiusPx * 1.35;
    final outerMaxR = radiusPx * 1.95;

    final x0 = math.max(0, (cx - outerMaxR).floor());
    final x1 = math.min(w - 1, (cx + outerMaxR).ceil());
    final y0 = math.max(0, (cy - outerMaxR).floor());
    final y1 = math.min(h - 1, (cy + outerMaxR).ceil());

    var innerSum = 0;
    var innerCount = 0;
    final outerValues = <int>[];

    final innerR2 = innerR * innerR;
    final outerMin2 = outerMinR * outerMinR;
    final outerMax2 = outerMaxR * outerMaxR;

    for (var y = y0; y <= y1; y++) {
      final dy = y - cy;
      final dy2 = dy * dy;
      final row = y * w;
      for (var x = x0; x <= x1; x++) {
        final dx = x - cx;
        final d2 = dx * dx + dy2;
        if (d2 <= innerR2) {
          innerSum += lum[row + x];
          innerCount++;
        } else if (d2 >= outerMin2 && d2 <= outerMax2) {
          outerValues.add(lum[row + x]);
        }
      }
    }

    if (innerCount == 0 || outerValues.isEmpty) return 0.0;
    outerValues.sort();
    final bgLum = outerValues[(outerValues.length * 0.75).floor()].toDouble();
    final innerMean = innerSum / innerCount;
    final denom = math.max(40.0, bgLum);
    return ((bgLum - innerMean) / denom).clamp(0.0, 1.0);
  }

  static DetectedOmrItem _classifyQuestion({
    required int questionNumber,
    required Map<AnswerChoice, double> fillScores,
    required Map<AnswerChoice, Point2D> bubbleCenters,
  }) {
    final sorted = fillScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final best = sorted[0];
    final second = sorted[1];
    final margin = best.value - second.value;

    const solidThreshold = 0.34;
    const blankThreshold = 0.21;
    const minSeparation = 0.10;

    if (best.value < blankThreshold) {
      return DetectedOmrItem(
        questionNumber: questionNumber,
        detectedChoice: null,
        status: ResponseStatus.blank,
        confidence: (1.0 - best.value / blankThreshold).clamp(0.5, 1.0),
        fillScores: fillScores,
        bubbleCenters: bubbleCenters,
      );
    }

    final filledCount = sorted.where((e) => e.value >= solidThreshold).length;
    if (filledCount >= 2 || (best.value >= 0.30 && margin < 0.06)) {
      return DetectedOmrItem(
        questionNumber: questionNumber,
        detectedChoice: null,
        status: ResponseStatus.multiple,
        confidence: 0.25,
        fillScores: fillScores,
        bubbleCenters: bubbleCenters,
        hasErasure: true,
      );
    }

    if (best.value >= solidThreshold && margin >= minSeparation) {
      final conf = ((best.value - 0.2) * 1.2 + margin).clamp(0.75, 0.99);
      return DetectedOmrItem(
        questionNumber: questionNumber,
        detectedChoice: best.key,
        status: ResponseStatus.detected,
        confidence: conf,
        fillScores: fillScores,
        bubbleCenters: bubbleCenters,
      );
    }

    return DetectedOmrItem(
      questionNumber: questionNumber,
      detectedChoice: best.key,
      status: ResponseStatus.lowConfidence,
      confidence: 0.55,
      fillScores: fillScores,
      bubbleCenters: bubbleCenters,
    );
  }
}
