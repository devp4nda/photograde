import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../models/scan_models.dart';

/// Upright Rec.601 grayscale buffer shared across scanner engines.
class LuminanceImage {
  const LuminanceImage({
    required this.lum,
    required this.width,
    required this.height,
  });

  final Uint8List lum;
  final int width;
  final int height;

  /// Decodes, EXIF-orients, downscales to `maxDim`, and extracts Rec.601 luminance once.
  static LuminanceImage fromEncodedBytes(
    Uint8List imageBytes, {
    int maxDim = 1150,
    int minDim = 200,
    String tooSmallMessage = 'Image resolution is too low to grade accurately.',
  }) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw const OmrScanException(
        'Could not decode image. Please select a valid JPG or PNG photo.',
      );
    }

    var oriented = img.bakeOrientation(decoded);
    if (oriented.width > maxDim || oriented.height > maxDim) {
      oriented = oriented.width >= oriented.height
          ? img.copyResize(
              oriented,
              width: maxDim,
              interpolation: img.Interpolation.average,
            )
          : img.copyResize(
              oriented,
              height: maxDim,
              interpolation: img.Interpolation.average,
            );
    }

    final w = oriented.width;
    final h = oriented.height;
    if (w < minDim || h < minDim) {
      throw OmrScanException(tooSmallMessage);
    }

    final lum = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      final rowOff = y * w;
      for (var x = 0; x < w; x++) {
        final px = oriented.getPixel(x, y);
        lum[rowOff + x] = (0.299 * px.r + 0.587 * px.g + 0.114 * px.b)
            .round()
            .clamp(0, 255);
      }
    }
    return LuminanceImage(lum: lum, width: w, height: h);
  }

  /// Returns a clockwise-rotated copy (`0`, `90`, `180`, or `270` degrees).
  LuminanceImage rotateCw(int degrees) {
    final norm = ((degrees % 360) + 360) % 360;
    if (norm == 0) return this;

    final w = width;
    final h = height;
    if (norm == 90) {
      final dstW = h;
      final dstH = w;
      final dst = Uint8List(dstW * dstH);
      for (var y = 0; y < h; y++) {
        final rowOff = y * w;
        final colTarget = h - 1 - y;
        for (var x = 0; x < w; x++) {
          dst[x * dstW + colTarget] = lum[rowOff + x];
        }
      }
      return LuminanceImage(lum: dst, width: dstW, height: dstH);
    }

    if (norm == 270) {
      final dstW = h;
      final dstH = w;
      final dst = Uint8List(dstW * dstH);
      for (var y = 0; y < h; y++) {
        final rowOff = y * w;
        for (var x = 0; x < w; x++) {
          dst[(w - 1 - x) * dstW + y] = lum[rowOff + x];
        }
      }
      return LuminanceImage(lum: dst, width: dstW, height: dstH);
    }

    if (norm == 180) {
      final len = lum.length;
      final dst = Uint8List(len);
      for (var i = 0; i < len; i++) {
        dst[len - 1 - i] = lum[i];
      }
      return LuminanceImage(lum: dst, width: w, height: h);
    }

    throw ArgumentError.value(degrees, 'degrees', 'Expected 0, 90, 180, or 270');
  }

  /// Applies a light 3×3 Gaussian blur `[1,2,1; 2,4,2; 1,2,1]/16` for crisp border detection.
  LuminanceImage blur3x3() {
    final w = width;
    final h = height;
    final dst = Uint8List.fromList(lum);
    for (var y = 1; y < h - 1; y++) {
      final rPrev = (y - 1) * w;
      final rCur = y * w;
      final rNext = (y + 1) * w;
      for (var x = 1; x < w - 1; x++) {
        final sum =
            lum[rPrev + x - 1] +
            (lum[rPrev + x] << 1) +
            lum[rPrev + x + 1] +
            (lum[rCur + x - 1] << 1) +
            (lum[rCur + x] << 2) +
            (lum[rCur + x + 1] << 1) +
            lum[rNext + x - 1] +
            (lum[rNext + x] << 1) +
            lum[rNext + x + 1];
        dst[rCur + x] = sum >> 4;
      }
    }
    return LuminanceImage(lum: dst, width: w, height: h);
  }

  /// Samples the 15th and 85th luminance percentiles across a sub-rectangle.
  ({int p15, int p85, int sampleCount}) sampleRectPercentiles({
    required int x0,
    required int y0,
    required int x1,
    required int y1,
    required int stepX,
    required int stepY,
  }) {
    final ix0 = x0.clamp(0, width - 1);
    final ix1 = x1.clamp(0, width - 1);
    final iy0 = y0.clamp(0, height - 1);
    final iy1 = y1.clamp(0, height - 1);
    if (ix1 < ix0 || iy1 < iy0) {
      return (p15: 0, p85: 0, sampleCount: 0);
    }
    final sx = math.max(1, stepX);
    final sy = math.max(1, stepY);
    final vals = <int>[];
    for (var y = iy0; y <= iy1; y += sy) {
      final row = y * width;
      for (var x = ix0; x <= ix1; x += sx) {
        vals.add(lum[row + x]);
      }
    }
    if (vals.isEmpty) {
      return (p15: 0, p85: 0, sampleCount: 0);
    }
    vals.sort();
    return (
      p15: vals[(vals.length * 0.15).floor()],
      p85: vals[(vals.length * 0.85).floor()],
      sampleCount: vals.length,
    );
  }
}
