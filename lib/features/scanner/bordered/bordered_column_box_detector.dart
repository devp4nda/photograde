import 'dart:math' as math;
import 'dart:typed_data';

import '../omr/homography.dart';
import '../shared/connected_components.dart';
import '../shared/geometry.dart';
import '../shared/integral_image.dart';
import '../shared/luminance_image.dart';
import 'bordered_scanner_config.dart';
import 'column_baseline_harmonizer.dart';

/// Multi-pass bordered-column detector with 90°/180°/270° auto-orientation and pitch recovery.
abstract final class BorderedColumnBoxDetector {
  /// Tries upright detection first (plus 180° check if internal ink is mirrored),
  /// then falls back to 270°/90° sideways orientations when too few boxes match.
  static ({
    LuminanceImage image,
    List<DetectedColumnBox> boxes,
    int rotationCw,
  })
  detectBoxesWithAutoOrientation({
    required LuminanceImage image,
    required int expectedColumns,
    required int neededColumns,
    BorderedBoxDetectionConfig config = const BorderedBoxDetectionConfig(),
  }) {
    final uprightBoxes = detectBoxes(
      image: image,
      expectedColumns: expectedColumns,
      neededColumns: neededColumns,
      config: config,
    );
    if (uprightBoxes.length >= neededColumns) {
      final uCenter0 = estimateBubbleZoneCenterU(
        image: image,
        boxes: uprightBoxes,
      );
      if (uCenter0 < config.bubbleZoneUprightMinU) {
        final rot180 = image.rotateCw(180);
        final boxes180 = detectBoxes(
          image: rot180,
          expectedColumns: expectedColumns,
          neededColumns: neededColumns,
          config: config,
        );
        if (boxes180.length >= neededColumns) {
          final uCenter180 = estimateBubbleZoneCenterU(
            image: rot180,
            boxes: boxes180,
          );
          if (uCenter180 > uCenter0 + config.orientationImprovementMargin) {
            return (image: rot180, boxes: boxes180, rotationCw: 180);
          }
        }
      }
      return (image: image, boxes: uprightBoxes, rotationCw: 0);
    }

    final rot270 = image.rotateCw(270);
    final boxes270 = detectBoxes(
      image: rot270,
      expectedColumns: expectedColumns,
      neededColumns: neededColumns,
      config: config,
    );
    double? score270;
    if (boxes270.length >= neededColumns) {
      score270 = estimateBubbleZoneCenterU(
        image: rot270,
        boxes: boxes270,
      );
      if (score270 >= config.bubbleZoneUprightMinU) {
        return (image: rot270, boxes: boxes270, rotationCw: 270);
      }
    }

    final rot90 = image.rotateCw(90);
    final boxes90 = detectBoxes(
      image: rot90,
      expectedColumns: expectedColumns,
      neededColumns: neededColumns,
      config: config,
    );
    if (boxes90.length >= neededColumns) {
      final score90 = estimateBubbleZoneCenterU(
        image: rot90,
        boxes: boxes90,
      );
      if (score270 == null || score90 > score270) {
        return (image: rot90, boxes: boxes90, rotationCw: 90);
      }
    }
    if (boxes270.length >= neededColumns) {
      return (image: rot270, boxes: boxes270, rotationCw: 270);
    }

    return (image: image, boxes: uprightBoxes, rotationCw: 0);
  }

  /// Estimates the horizontal uprightness score (`0..1`) of internal column ink,
  /// blending segment-normalized ink center-of-mass and right-vs-left margin balance.
  static double estimateBubbleZoneCenterU({
    required LuminanceImage image,
    required List<DetectedColumnBox> boxes,
  }) {
    final lum = image.lum;
    final w = image.width;
    final h = image.height;
    var weightedU = 0.0;
    var totalWeight = 0.0;
    var leftInk = 0.0;
    var rightInk = 0.0;

    final rowVals = List<int>.filled(32, 255);
    final segBuf = List<int>.filled(8, 255);
    final segWhite = List<double>.filled(4, 240.0);

    for (final box in boxes.take(3)) {
      final hom = ProjectiveHomography.fromUnitSquare(box.corners);
      for (var r = 0; r < 18; r++) {
        final v = 0.05 + (r / 17.0) * 0.90;
        for (var i = 0; i < 32; i++) {
          final u = 0.04 + (i / 31.0) * 0.92;
          final pt = hom.transform(u, v);
          final px = pt.x.round().clamp(0, w - 1);
          final py = pt.y.round().clamp(0, h - 1);
          rowVals[i] = lum[py * w + px];
        }
        for (var s = 0; s < 4; s++) {
          final base = s * 8;
          for (var k = 0; k < 8; k++) {
            segBuf[k] = rowVals[base + k];
          }
          segBuf.sort();
          segWhite[s] = segBuf[6].toDouble();
        }
        for (var i = 0; i < 32; i++) {
          final bg = segWhite[i ~/ 8];
          final u = 0.04 + (i / 31.0) * 0.92;
          final dark = math.min(40.0, math.max(0.0, (bg - rowVals[i]) - 10.0));
          weightedU += u * dark;
          totalWeight += dark;
          if (u < 0.24) {
            leftInk += dark;
          } else if (u >= 0.78) {
            rightInk += dark;
          }
        }
      }
    }
    final segWeightedU = totalWeight <= 1e-3 ? 0.55 : weightedU / totalWeight;
    final lrFrac = (leftInk + rightInk) <= 1e-3
        ? 0.5
        : rightInk / (leftInk + rightInk);
    return 0.5 * segWeightedU + 0.5 * lrFrac;
  }

  static List<DetectedColumnBox> detectBoxes({
    required LuminanceImage image,
    required int expectedColumns,
    required int neededColumns,
    BorderedBoxDetectionConfig config = const BorderedBoxDetectionConfig(),
  }) {
    final w = image.width;
    final h = image.height;
    final adaptRadius = math.max(
      config.minAdaptiveRadius,
      (math.min(w, h) * config.adaptiveRadiusFraction).round(),
    );

    // Pass 1: 3x3 blurred + 1-px dilation.
    final blurred = image.blur3x3();
    final blurredIntegral = IntegralImage.fromLuminance(blurred.lum, w, h);
    final darkPass1 = blurredIntegral.buildAdaptiveDarkMask(
      lum: blurred.lum,
      radius: adaptRadius,
      brightDelta: config.pass1BrightDelta,
      normalDelta: config.pass1NormalDelta,
    );
    var boxes = _extractColumnBoxesWithDilation(
      rawDark: darkPass1,
      image: image,
      dilationRadius: 1,
      expectedColumns: expectedColumns,
      config: config,
    );

    if (boxes.length < neededColumns) {
      // Reuse one unblurred IntegralImage across Pass 2 & Pass 3.
      final rawIntegral = IntegralImage.fromLuminance(image.lum, w, h);

      final darkPass2 = rawIntegral.buildAdaptiveDarkMask(
        lum: image.lum,
        radius: adaptRadius,
        brightDelta: config.pass2BrightDelta,
        normalDelta: config.pass2NormalDelta,
      );
      final boxes2 = _extractColumnBoxesWithDilation(
        rawDark: darkPass2,
        image: image,
        dilationRadius: 2,
        expectedColumns: expectedColumns,
        config: config,
      );
      if (boxes2.length > boxes.length) {
        boxes = boxes2;
      }

      if (boxes.length < neededColumns) {
        final darkPass3 = rawIntegral.buildAdaptiveDarkMask(
          lum: image.lum,
          radius: adaptRadius,
          brightDelta: config.pass3BrightDelta,
          normalDelta: config.pass3NormalDelta,
        );
        final boxes3 = _extractColumnBoxesWithDilation(
          rawDark: darkPass3,
          image: image,
          dilationRadius: 1,
          expectedColumns: expectedColumns,
          config: config,
        );
        if (boxes3.length > boxes.length) {
          boxes = boxes3;
        }
      }
    }

    if (boxes.length >= 2 && boxes.length < neededColumns) {
      boxes = ColumnBaselineHarmonizer.recoverMissingColumnsBySpacing(
        boxes: boxes,
        image: image,
        neededColumns: neededColumns,
      );
    }

    return boxes;
  }

  static List<DetectedColumnBox> _extractColumnBoxesWithDilation({
    required Uint8List rawDark,
    required LuminanceImage image,
    required int dilationRadius,
    required int expectedColumns,
    required BorderedBoxDetectionConfig config,
  }) {
    final w = image.width;
    final h = image.height;
    final dilated = dilateSeparable(
      rawDark: rawDark,
      width: w,
      height: h,
      radius: dilationRadius,
    );

    final candidates = <DetectedColumnBox>[];
    final minWidthFrac = expectedColumns >= 4
        ? config.minWidthFractionNarrow
        : config.minWidthFractionStandard;

    ConnectedComponentsScanner.scanRoi(
      mask: dilated,
      rawMask: rawDark,
      width: w,
      height: h,
      rx0: 0,
      ry0: 0,
      rx1: w - 1,
      ry1: h - 1,
      seedInset: dilationRadius,
      onComponent: (stats, takeRawPixels) {
        final approxW =
            (stats.tl.distanceTo(stats.tr) + stats.bl.distanceTo(stats.br)) /
            2.0;
        final approxH =
            (stats.tl.distanceTo(stats.bl) + stats.tr.distanceTo(stats.br)) /
            2.0;

        if (approxW < w * minWidthFrac || approxW > w * config.maxWidthFraction) {
          return;
        }
        if (approxH < h * config.minHeightFraction ||
            approxH > h * config.maxHeightFraction) {
          return;
        }
        final aspect = approxH / approxW;
        if (aspect < config.minAspectRatio || aspect > config.maxAspectRatio) {
          return;
        }

        final fillRatio = stats.count / math.max(1.0, approxW * approxH);
        if (fillRatio > config.maxFillRatio) return;

        final refinedCorners =
            ColumnBaselineHarmonizer.fitQuadFromComponentPixels(
              compPixels: takeRawPixels(),
              w: w,
              roughCorners: [stats.tl, stats.tr, stats.br, stats.bl],
            );

        final refinedQuad = Quad2D(refinedCorners);
        final wBal = refinedQuad.widthBalance;
        final hBal = refinedQuad.heightBalance;
        if (wBal < config.minEdgeBalance ||
            wBal > config.maxEdgeBalance ||
            hBal < config.minEdgeBalance ||
            hBal > config.maxEdgeBalance) {
          return;
        }

        candidates.add(
          DetectedColumnBox(
            corners: refinedCorners,
            minX: stats.minX,
            maxX: stats.maxX,
            minY: stats.minY,
            maxY: stats.maxY,
          ),
        );
      },
    );

    if (candidates.isEmpty) return const [];

    List<DetectedColumnBox> bestCluster = const [];
    var bestClusterScore = -1.0;

    for (final seed in candidates) {
      final refW = seed.avgWidth;
      final refH = seed.avgHeight;
      final cluster = <DetectedColumnBox>[];

      for (final c in candidates) {
        final wRatio = c.avgWidth / refW;
        final hRatio = c.avgHeight / refH;
        final alignedY =
            (c.topY - seed.topY).abs() <= refH * 0.30 ||
            (c.bottomY - seed.bottomY).abs() <= refH * 0.30;
        if (wRatio >= 0.72 &&
            wRatio <= 1.32 &&
            hRatio >= 0.65 &&
            hRatio <= 1.35 &&
            alignedY) {
          cluster.add(c);
        }
      }

      cluster.sort(
        (a, b) => (b.avgWidth * b.avgHeight).compareTo(a.avgWidth * a.avgHeight),
      );
      final deduped = <DetectedColumnBox>[];
      for (final box in cluster) {
        final overlaps = deduped.any(
          (other) => (other.centerX - box.centerX).abs() < refW * 0.5,
        );
        if (!overlaps) deduped.add(box);
      }

      final areaSum = deduped.fold<double>(
        0.0,
        (s, b) => s + b.avgWidth * b.avgHeight,
      );
      final cappedCount = math.min(deduped.length, expectedColumns);
      final score = cappedCount * 1e9 + areaSum;
      if (score > bestClusterScore) {
        bestClusterScore = score;
        bestCluster = deduped;
      }
    }

    bestCluster.sort((a, b) => a.centerX.compareTo(b.centerX));
    final selected = bestCluster.take(expectedColumns).toList();

    return ColumnBaselineHarmonizer.harmonizeColumnBaselines(
      boxes: selected,
      image: image,
    );
  }
}
