import 'dart:math' as math;
import 'dart:typed_data';

import '../omr/homography.dart';
import 'bordered_scanner_config.dart';

/// Measures local paper background, recentered bubble fill density, and X cross-out density.
abstract final class BubblePhotometrySampler {
  static double estimateBubbleLocalBg({
    required Uint8List lum,
    required int w,
    required int h,
    required ProjectiveHomography homography,
    required double u,
    required double v,
    required double du,
    required double dv,
  }) {
    final samples = List<int>.filled(12, 240);
    final offsets = <(double, double)>[
      (-du * 0.50, 0.0),
      (du * 0.50, 0.0),
      (-du * 0.50, -dv * 0.48),
      (du * 0.50, -dv * 0.48),
      (-du * 0.50, dv * 0.48),
      (du * 0.50, dv * 0.48),
      (0.0, -dv * 0.50),
      (0.0, dv * 0.50),
      (-du * 0.25, -dv * 0.50),
      (du * 0.25, -dv * 0.50),
      (-du * 0.25, dv * 0.50),
      (du * 0.25, dv * 0.50),
    ];

    for (var i = 0; i < offsets.length; i++) {
      final (ou, ov) = offsets[i];
      final su = (u + ou).clamp(0.03, 0.97);
      final sv = (v + ov).clamp(0.008, 0.992);
      final pt = homography.transform(su, sv);
      final px = pt.x.round().clamp(0, w - 1);
      final py = pt.y.round().clamp(0, h - 1);
      samples[i] = lum[py * w + px];
    }
    samples.sort();
    return samples[(samples.length * 0.80).floor()].toDouble();
  }

  /// Micro-recenters `(cx0, cy0)` onto the bubble's ink centroid (using a fast 5-point
  /// coarse empty gate before probing all 25 offsets) and measures fill + X cross-outs.
  static ({double fill, double crossOut, double cx, double cy})
  recenterAndMeasureBubble({
    required Uint8List lum,
    required int w,
    required int h,
    required double cx0,
    required double cy0,
    required double rx,
    required double ry,
    required double paperBgLum,
    required bool allowTopDiag,
    required bool allowBottomDiag,
    required bool enableRecenter,
    BubbleMeasurementConfig config = const BubbleMeasurementConfig(),
  }) {
    var bestCx = cx0;
    var bestCy = cy0;

    if (enableRecenter) {
      final maxOx = math.min(config.maxRecenterShiftX, rx * 0.35);
      final maxOy = math.min(config.maxRecenterShiftY, ry * 0.38);
      final stepX = math.max(1.0, maxOx / 2.0);
      final stepY = math.max(1.0, maxOy / 2.0);

      double probeAt(int ix, int iy) {
        return measureInnerOvalFill(
          lum: lum,
          w: w,
          h: h,
          cx: cx0 + ix * stepX,
          cy: cy0 + iy * stepY,
          rx: rx,
          ry: ry,
          paperBgLum: paperBgLum,
        );
      }

      const crossOffsets = <(int, int)>[
        (0, 0),
        (-1, 0),
        (1, 0),
        (0, -1),
        (0, 1),
      ];
      var skipFullGrid = false;
      final probed = <({double ox, double oy, double fill})>[];
      var peakFill = -1.0;

      if (config.enableCoarseToFineGate) {
        var maxCrossFill = 0.0;
        for (final (ix, iy) in crossOffsets) {
          final f = probeAt(ix, iy);
          if (f > maxCrossFill) maxCrossFill = f;
          final eff = f - (ix.abs() + iy.abs()) * 0.004;
          if (eff > peakFill) peakFill = eff;
          probed.add((ox: ix * stepX, oy: iy * stepY, fill: f));
        }
        if (maxCrossFill < config.coarseEmptyCutoff) {
          skipFullGrid = true;
        }
      }

      if (!skipFullGrid) {
        for (var iy = -2; iy <= 2; iy++) {
          final oy = iy * stepY;
          for (var ix = -2; ix <= 2; ix++) {
            if (config.enableCoarseToFineGate &&
                crossOffsets.contains((ix, iy))) {
              continue;
            }
            final ox = ix * stepX;
            final f = probeAt(ix, iy);
            final distPen = (ix.abs() + iy.abs()) * 0.004;
            final eff = f - distPen;
            probed.add((ox: ox, oy: oy, fill: f));
            if (eff > peakFill) {
              peakFill = eff;
            }
          }
        }

        if (peakFill >= config.peakFillSnapThreshold) {
          final cutoff = peakFill * config.peakFillCutoffRatio;
          var sumOx = 0.0;
          var sumOy = 0.0;
          var sumW = 0.0;
          for (final p in probed) {
            if (p.fill >= cutoff) {
              final weight = p.fill;
              sumOx += p.ox * weight;
              sumOy += p.oy * weight;
              sumW += weight;
            }
          }
          if (sumW > 0) {
            bestCx = cx0 + sumOx / sumW;
            bestCy = cy0 + sumOy / sumW;
          }
        }
      }
    }

    final measured = measureOvalAndCrossOut(
      lum: lum,
      w: w,
      h: h,
      cx: bestCx,
      cy: bestCy,
      rx: rx,
      ry: ry,
      paperBgLum: paperBgLum,
      allowTopDiag: allowTopDiag,
      allowBottomDiag: allowBottomDiag,
      config: config,
    );

    return (
      fill: measured.fill,
      crossOut: measured.crossOut,
      cx: bestCx,
      cy: bestCy,
    );
  }

  static double measureInnerOvalFill({
    required Uint8List lum,
    required int w,
    required int h,
    required double cx,
    required double cy,
    required double rx,
    required double ry,
    required double paperBgLum,
  }) {
    final maxDx = (rx * 0.75).ceil();
    final maxDy = (ry * 0.75).ceil();
    final x0 = math.max(0, (cx - maxDx).floor());
    final x1 = math.min(w - 1, (cx + maxDx).ceil());
    final y0 = math.max(0, (cy - maxDy).floor());
    final y1 = math.min(h - 1, (cy + maxDy).ceil());

    var innerSum = 0;
    var innerCount = 0;

    for (var y = y0; y <= y1; y++) {
      final ny = (y - cy) / ry;
      final ny2 = ny * ny;
      final row = y * w;
      for (var x = x0; x <= x1; x++) {
        final nx = (x - cx) / rx;
        if (nx * nx + ny2 <= 0.49) {
          innerSum += lum[row + x];
          innerCount++;
        }
      }
    }
    if (innerCount == 0) return 0.0;
    final innerMean = innerSum / innerCount;
    return ((paperBgLum - innerMean) / math.max(40.0, paperBgLum)).clamp(
      0.0,
      1.0,
    );
  }

  static ({double fill, double crossOut}) measureOvalAndCrossOut({
    required Uint8List lum,
    required int w,
    required int h,
    required double cx,
    required double cy,
    required double rx,
    required double ry,
    required double paperBgLum,
    bool allowTopDiag = true,
    bool allowBottomDiag = true,
    BubbleMeasurementConfig config = const BubbleMeasurementConfig(),
  }) {
    final maxDx = (rx * 1.65).ceil();
    final maxDy = (ry * 1.65).ceil();
    final x0 = math.max(0, (cx - maxDx).floor());
    final x1 = math.min(w - 1, (cx + maxDx).ceil());
    final y0 = math.max(0, (cy - maxDy).floor());
    final y1 = math.min(h - 1, (cy + maxDy).ceil());

    var innerSum = 0;
    var innerCount = 0;
    final quadDark = List<int>.filled(4, 0);
    final quadCount = List<int>.filled(4, 0);

    final darkStrokeCutoff =
        paperBgLum -
        math.max(
          config.darkStrokeMinDelta,
          paperBgLum * config.darkStrokeBgRatio,
        );

    for (var y = y0; y <= y1; y++) {
      final ny = (y - cy) / ry;
      final ny2 = ny * ny;
      final row = y * w;
      for (var x = x0; x <= x1; x++) {
        final nx = (x - cx) / rx;
        final ell = nx * nx + ny2;

        if (ell <= 0.49) {
          innerSum += lum[row + x];
          innerCount++;
        } else if (ell >= 1.35 &&
            ell <= 2.40 &&
            nx.abs() >= 0.55 &&
            ny.abs() >= 0.50 &&
            (allowTopDiag || ny > 0) &&
            (allowBottomDiag || ny < 0)) {
          final qIdx = (nx >= 0 ? 1 : 0) + (ny >= 0 ? 2 : 0);
          quadCount[qIdx]++;
          if (lum[row + x] < darkStrokeCutoff) {
            quadDark[qIdx]++;
          }
        }
      }
    }

    if (innerCount == 0) return (fill: 0.0, crossOut: 0.0);
    final innerMean = innerSum / innerCount;
    final fill = ((paperBgLum - innerMean) / math.max(40.0, paperBgLum)).clamp(
      0.0,
      1.0,
    );

    final quadRatios = <double>[
      for (var q = 0; q < 4; q++)
        quadCount[q] == 0 ? 0.0 : (quadDark[q] / quadCount[q]).clamp(0.0, 1.0),
    ]..sort();
    final crossOut = quadRatios[1];
    return (fill: fill, crossOut: crossOut);
  }
}
