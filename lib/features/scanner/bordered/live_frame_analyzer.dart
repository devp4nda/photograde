import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import '../omr/omr_models.dart';
import '../shared/geometry.dart';
import 'bordered_column_scanner.dart';

/// Quality-gate thresholds for live camera preview lock-on and auto-capture.
class LiveCaptureGateConfig {
  const LiveCaptureGateConfig({
    this.targetMaxDim = 640,
    this.minSpanWidthFrac = 0.48,
    this.minSpanHeightFrac = 0.28,
    this.minMarginXFrac = 0.015,
    this.minMarginYFrac = 0.02,
    this.minEdgeBalance = 0.84,
    this.maxEdgeBalance = 1.19,
    this.maxTiltDeg = 8.5,
    this.minSharpness = 32.0,
    this.minPaperWhite = 105,
    this.maxLightingDropFrac = 0.30,
  });

  final int targetMaxDim;
  final double minSpanWidthFrac;
  final double minSpanHeightFrac;
  final double minMarginXFrac;
  final double minMarginYFrac;
  final double minEdgeBalance;
  final double maxEdgeBalance;
  final double maxTiltDeg;
  final double minSharpness;
  final int minPaperWhite;
  final double maxLightingDropFrac;
}

/// Real-time preview analysis result for bordered-column camera lock-on & auto-capture.
class LivePreviewAnalysis {
  const LivePreviewAnalysis({
    required this.boxPolygonsNormalized,
    required this.detectedColumns,
    required this.expectedColumns,
    required this.isWellFramed,
    required this.isFlat,
    required this.isSharp,
    required this.isEvenlyLit,
    required this.guidance,
    required this.previewWidth,
    required this.previewHeight,
  });

  /// Each entry is 4 normalized points `[TL, TR, BR, BL]` in `[0..1]^2`
  /// matching the upright preview frame coordinate space.
  final List<List<Point2D>> boxPolygonsNormalized;
  final int detectedColumns;
  final int expectedColumns;
  final bool isWellFramed;
  final bool isFlat;
  final bool isSharp;
  final bool isEvenlyLit;
  final String guidance;
  final int previewWidth;
  final int previewHeight;

  bool get isReadyToCapture =>
      detectedColumns >= expectedColumns &&
      isWellFramed &&
      isFlat &&
      isSharp &&
      isEvenlyLit;
}

/// Camera frame analyzer that inspects downsampled Y-plane frames (~640px)
/// to drive live box overlays and quality-gated auto-capture (flatness <= 8.5°).
class LiveFrameAnalyzer {
  static Future<LivePreviewAnalysis> analyzeYPlane({
    required Uint8List yBytes,
    required int srcWidth,
    required int srcHeight,
    required int bytesPerRow,
    int bytesPerPixel = 1,
    required int sensorOrientation,
    required int expectedColumns,
    LiveCaptureGateConfig config = const LiveCaptureGateConfig(),
  }) {
    return Isolate.run(
      () => analyzeYPlaneSync(
        yBytes: yBytes,
        srcWidth: srcWidth,
        srcHeight: srcHeight,
        bytesPerRow: bytesPerRow,
        bytesPerPixel: bytesPerPixel,
        sensorOrientation: sensorOrientation,
        expectedColumns: expectedColumns,
        config: config,
      ),
    );
  }

  static LivePreviewAnalysis analyzeYPlaneSync({
    required Uint8List yBytes,
    required int srcWidth,
    required int srcHeight,
    required int bytesPerRow,
    int bytesPerPixel = 1,
    required int sensorOrientation,
    required int expectedColumns,
    LiveCaptureGateConfig config = const LiveCaptureGateConfig(),
  }) {
    final sampled = downsampleAndOrientYPlane(
      yBytes: yBytes,
      srcWidth: srcWidth,
      srcHeight: srcHeight,
      bytesPerRow: bytesPerRow,
      bytesPerPixel: bytesPerPixel,
      sensorOrientation: sensorOrientation,
      targetMaxDim: config.targetMaxDim,
    );

    return analyzeGrayscaleBufferSync(
      lum: sampled.avgLum,
      borderLum: sampled.minLum,
      w: sampled.w,
      h: sampled.h,
      expectedColumns: expectedColumns,
      config: config,
    );
  }

  /// Evaluates box lock-on and all 4 capture quality gates on an upright grayscale buffer.
  static LivePreviewAnalysis analyzeGrayscaleBufferSync({
    required Uint8List lum,
    Uint8List? borderLum,
    required int w,
    required int h,
    required int expectedColumns,
    LiveCaptureGateConfig config = const LiveCaptureGateConfig(),
  }) {
    if (w < 3 || h < 3 || lum.length < w * h) {
      return LivePreviewAnalysis(
        boxPolygonsNormalized: const [],
        detectedColumns: 0,
        expectedColumns: expectedColumns,
        isWellFramed: false,
        isFlat: false,
        isSharp: false,
        isEvenlyLit: false,
        guidance: 'Point camera at the $expectedColumns bordered answer columns',
        previewWidth: w,
        previewHeight: h,
      );
    }

    final quads = BorderedColumnScannerEngine.detectColumnQuadsFromLuminance(
      lum: borderLum ?? lum,
      w: w,
      h: h,
      expectedColumns: expectedColumns,
    );

    final normalizedPolys = quads
        .map(
          (q) => q
              .map(
                (pt) => Point2D(
                  (pt.x / w).clamp(0.0, 1.0),
                  (pt.y / h).clamp(0.0, 1.0),
                ),
              )
              .toList(),
        )
        .toList();

    final found = quads.length;
    if (found < expectedColumns) {
      return LivePreviewAnalysis(
        boxPolygonsNormalized: normalizedPolys,
        detectedColumns: found,
        expectedColumns: expectedColumns,
        isWellFramed: false,
        isFlat: false,
        isSharp: false,
        isEvenlyLit: false,
        guidance: found == 0
            ? 'Point camera at the $expectedColumns bordered answer columns'
            : 'Detected $found of $expectedColumns columns — fit all columns inside frame',
        previewWidth: w,
        previewHeight: h,
      );
    }

    final framing = evaluateFraming(quads: quads, w: w, h: h, config: config);
    final isFlat = evaluateFlatness(quads: quads, config: config);
    final sharpness = _measureRegionSharpness(
      lum: lum,
      w: w,
      x0: framing.minX.round().clamp(1, w - 2),
      y0: framing.minY.round().clamp(1, h - 2),
      x1: framing.maxX.round().clamp(1, w - 2),
      y1: framing.maxY.round().clamp(1, h - 2),
    );
    final isSharp = sharpness >= config.minSharpness;
    final isEvenlyLit = evaluateLightingUniformity(
      lum: lum,
      w: w,
      h: h,
      quads: quads,
      config: config,
    );

    final guidance = buildGuidanceMessage(
      isWellFramed: framing.isWellFramed,
      uncropped: framing.uncropped,
      isFlat: isFlat,
      isEvenlyLit: isEvenlyLit,
      isSharp: isSharp,
    );

    return LivePreviewAnalysis(
      boxPolygonsNormalized: normalizedPolys,
      detectedColumns: found,
      expectedColumns: expectedColumns,
      isWellFramed: framing.isWellFramed,
      isFlat: isFlat,
      isSharp: isSharp,
      isEvenlyLit: isEvenlyLit,
      guidance: guidance,
      previewWidth: w,
      previewHeight: h,
    );
  }

  static ({
    bool isWellFramed,
    bool uncropped,
    double minX,
    double maxX,
    double minY,
    double maxY,
  })
  evaluateFraming({
    required List<List<Point2D>> quads,
    required int w,
    required int h,
    LiveCaptureGateConfig config = const LiveCaptureGateConfig(),
  }) {
    var minX = double.infinity;
    var maxX = 0.0;
    var minY = double.infinity;
    var maxY = 0.0;
    for (final q in quads) {
      for (final p in q) {
        if (p.x < minX) minX = p.x;
        if (p.x > maxX) maxX = p.x;
        if (p.y < minY) minY = p.y;
        if (p.y > maxY) maxY = p.y;
      }
    }
    final spanWFrac = (maxX - minX) / w;
    final spanHFrac = (maxY - minY) / h;
    final uncropped =
        minX >= w * config.minMarginXFrac &&
        maxX <= w * (1.0 - config.minMarginXFrac) &&
        minY >= h * config.minMarginYFrac &&
        maxY <= h * (1.0 - config.minMarginYFrac);
    final isWellFramed =
        spanWFrac >= config.minSpanWidthFrac &&
        spanHFrac >= config.minSpanHeightFrac &&
        uncropped;
    return (
      isWellFramed: isWellFramed,
      uncropped: uncropped,
      minX: minX,
      maxX: maxX,
      minY: minY,
      maxY: maxY,
    );
  }

  static bool evaluateFlatness({
    required List<List<Point2D>> quads,
    LiveCaptureGateConfig config = const LiveCaptureGateConfig(),
  }) {
    for (final corners in quads) {
      final q = Quad2D(corners);
      final wRatio = q.widthBalance;
      final hRatio = q.heightBalance;
      final tiltRad = math.atan2(
        (q.bl.x - q.tl.x).abs(),
        (q.bl.y - q.tl.y).abs(),
      );
      final tiltDeg = tiltRad * 180.0 / math.pi;

      if (wRatio < config.minEdgeBalance ||
          wRatio > config.maxEdgeBalance ||
          hRatio < config.minEdgeBalance ||
          hRatio > config.maxEdgeBalance ||
          tiltDeg > config.maxTiltDeg) {
        return false;
      }
    }
    return true;
  }

  static bool evaluateLightingUniformity({
    required Uint8List lum,
    required int w,
    required int h,
    required List<List<Point2D>> quads,
    LiveCaptureGateConfig config = const LiveCaptureGateConfig(),
  }) {
    final colWhites = <double>[];
    for (final q in quads) {
      final bx0 = math.min(q[0].x, q[3].x).round().clamp(0, w - 1);
      final bx1 = math.max(q[1].x, q[2].x).round().clamp(0, w - 1);
      final by0 = math.min(q[0].y, q[1].y).round().clamp(0, h - 1);
      final by1 = math.max(q[2].y, q[3].y).round().clamp(0, h - 1);
      final samples = <int>[];
      final stepX = math.max(2, (bx1 - bx0) ~/ 10);
      final stepY = math.max(2, (by1 - by0) ~/ 16);
      for (var y = by0; y <= by1; y += stepY) {
        final row = y * w;
        for (var x = bx0; x <= bx1; x += stepX) {
          samples.add(lum[row + x]);
        }
      }
      if (samples.isNotEmpty) {
        samples.sort();
        colWhites.add(samples[(samples.length * 0.82).floor()].toDouble());
      }
    }
    if (colWhites.length >= 2) {
      final minW = colWhites.reduce(math.min);
      final maxW = colWhites.reduce(math.max);
      if (minW < config.minPaperWhite ||
          (maxW > 1 && (maxW - minW) / maxW > config.maxLightingDropFrac)) {
        return false;
      }
    }
    return true;
  }

  static String buildGuidanceMessage({
    required bool isWellFramed,
    required bool uncropped,
    required bool isFlat,
    required bool isEvenlyLit,
    required bool isSharp,
  }) {
    if (!isWellFramed) {
      return uncropped
          ? 'Move slightly closer to fill the frame'
          : 'Move slightly back so borders are uncropped';
    }
    if (!isFlat) return 'Hold phone flatter and parallel to the paper';
    if (!isEvenlyLit) return 'Reduce heavy shadows across the sheet';
    if (!isSharp) return 'Hold steady to let camera focus...';
    return 'Locked on — hold steady...';
  }

  /// Downsamples and rotates a camera Y-plane (or BGRA8888 plane) buffer
  /// into an upright portrait grayscale image, computing block-average and block-minimum luminance.
  static ({Uint8List avgLum, Uint8List minLum, int w, int h})
  downsampleAndOrientYPlane({
    required Uint8List yBytes,
    required int srcWidth,
    required int srcHeight,
    required int bytesPerRow,
    required int bytesPerPixel,
    required int sensorOrientation,
    required int targetMaxDim,
  }) {
    final maxSrc = math.max(srcWidth, srcHeight);
    final stride = math.max(1, (maxSrc / targetMaxDim).ceil());
    final dsW = math.max(1, srcWidth ~/ stride);
    final dsH = math.max(1, srcHeight ~/ stride);

    final rot = ((sensorOrientation % 360) + 360) % 360;
    final swapAxes = rot == 90 || rot == 270;
    final outW = swapAxes ? dsH : dsW;
    final outH = swapAxes ? dsW : dsH;
    final avgOut = Uint8List(outW * outH);
    final minOut = Uint8List(outW * outH);
    final bpp = math.max(1, bytesPerPixel);
    final len = yBytes.length;

    if (bpp < 3) {
      // Specialized Android Y-plane (and 1-2 byte pixel stride) fast path.
      for (var dy = 0; dy < dsH; dy++) {
        final sy0 = dy * stride;
        final sy1 = math.min(srcHeight, sy0 + stride);
        for (var dx = 0; dx < dsW; dx++) {
          final sx0 = dx * stride;
          final sx1 = math.min(srcWidth, sx0 + stride);

          var sum = 0;
          var minVal = 255;
          var cnt = 0;
          for (var sy = sy0; sy < sy1; sy++) {
            final srcRow = sy * bytesPerRow;
            for (var sx = sx0; sx < sx1; sx++) {
              final srcIdx = srcRow + sx * bpp;
              final val = srcIdx < len ? yBytes[srcIdx] : 128;
              sum += val;
              if (val < minVal) minVal = val;
              cnt++;
            }
          }
          final dstIdx = _rotatedDstIndex(
            dx: dx,
            dy: dy,
            dsW: dsW,
            dsH: dsH,
            outW: outW,
            rot: rot,
          );
          avgOut[dstIdx] = cnt > 0 ? (sum ~/ cnt) : 128;
          minOut[dstIdx] = minVal;
        }
      }
      return (avgLum: avgOut, minLum: minOut, w: outW, h: outH);
    }

    // Specialized BGRA8888 / >= 3 bpp path.
    for (var dy = 0; dy < dsH; dy++) {
      final sy0 = dy * stride;
      final sy1 = math.min(srcHeight, sy0 + stride);
      for (var dx = 0; dx < dsW; dx++) {
        final sx0 = dx * stride;
        final sx1 = math.min(srcWidth, sx0 + stride);

        var sum = 0;
        var minVal = 255;
        var cnt = 0;
        for (var sy = sy0; sy < sy1; sy++) {
          final srcRow = sy * bytesPerRow;
          for (var sx = sx0; sx < sx1; sx++) {
            final srcIdx = srcRow + sx * bpp;
            final int val;
            if (srcIdx + 2 < len) {
              final b = yBytes[srcIdx];
              final g = yBytes[srcIdx + 1];
              final r = yBytes[srcIdx + 2];
              val = (0.299 * r + 0.587 * g + 0.114 * b).round().clamp(0, 255);
            } else {
              val = srcIdx < len ? yBytes[srcIdx] : 128;
            }
            sum += val;
            if (val < minVal) minVal = val;
            cnt++;
          }
        }
        final dstIdx = _rotatedDstIndex(
          dx: dx,
          dy: dy,
          dsW: dsW,
          dsH: dsH,
          outW: outW,
          rot: rot,
        );
        avgOut[dstIdx] = cnt > 0 ? (sum ~/ cnt) : 128;
        minOut[dstIdx] = minVal;
      }
    }

    return (avgLum: avgOut, minLum: minOut, w: outW, h: outH);
  }

  static int _rotatedDstIndex({
    required int dx,
    required int dy,
    required int dsW,
    required int dsH,
    required int outW,
    required int rot,
  }) {
    final int ox;
    final int oy;
    switch (rot) {
      case 90:
        ox = dsH - 1 - dy;
        oy = dx;
      case 270:
        ox = dy;
        oy = dsW - 1 - dx;
      case 180:
        ox = dsW - 1 - dx;
        oy = dsH - 1 - dy;
      default:
        ox = dx;
        oy = dy;
    }
    return oy * outW + ox;
  }

  static double _measureRegionSharpness({
    required Uint8List lum,
    required int w,
    required int x0,
    required int y0,
    required int x1,
    required int y1,
  }) {
    var sum = 0.0;
    var sumSq = 0.0;
    var count = 0;

    for (var y = y0; y <= y1; y += 2) {
      final row = y * w;
      for (var x = x0; x <= x1; x += 2) {
        final lap =
            (-4 * lum[row + x] +
                    lum[row + x - 1] +
                    lum[row + x + 1] +
                    lum[row - w + x] +
                    lum[row + w + x])
                .toDouble();
        sum += lap;
        sumSq += lap * lap;
        count++;
      }
    }
    if (count < 10) return 0.0;
    final mean = sum / count;
    return (sumSq / count) - (mean * mean);
  }
}
