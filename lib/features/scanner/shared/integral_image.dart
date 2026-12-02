import 'dart:math' as math;
import 'dart:typed_data';

/// Summed-area table over an 8-bit grayscale buffer for O(1) window means.
class IntegralImage {
  const IntegralImage._({
    required this.integral,
    required this.width,
    required this.height,
  });

  final Int32List integral;
  final int width;
  final int height;

  static IntegralImage fromLuminance(Uint8List lum, int width, int height) {
    final integral = Int32List((width + 1) * (height + 1));
    final stride = width + 1;
    for (var y = 0; y < height; y++) {
      var rowSum = 0;
      final rowOff = y * width;
      final iRow = (y + 1) * stride;
      final prevIRow = y * stride;
      for (var x = 0; x < width; x++) {
        rowSum += lum[rowOff + x];
        integral[iRow + x + 1] = integral[prevIRow + x + 1] + rowSum;
      }
    }
    return IntegralImage._(integral: integral, width: width, height: height);
  }

  double windowMean(int cx, int cy, int radius) {
    final x0 = math.max(0, cx - radius);
    final y0 = math.max(0, cy - radius);
    final x1 = math.min(width - 1, cx + radius);
    final y1 = math.min(height - 1, cy + radius);
    final area = (x1 - x0 + 1) * (y1 - y0 + 1);
    final stride = width + 1;
    final sum =
        integral[(y1 + 1) * stride + (x1 + 1)] -
        integral[y0 * stride + (x1 + 1)] -
        integral[(y1 + 1) * stride + x0] +
        integral[y0 * stride + x0];
    return sum / area;
  }

  /// Builds a binary mask (`0` or `1`) marking pixels sufficiently darker than their local mean.
  Uint8List buildAdaptiveDarkMask({
    required Uint8List lum,
    required int radius,
    required double brightDelta,
    required double normalDelta,
    double brightThreshold = 210,
    int maxDarkLuminance = 245,
  }) {
    final rawDark = Uint8List(width * height);
    for (var y = 0; y < height; y++) {
      final rowOff = y * width;
      for (var x = 0; x < width; x++) {
        final idx = rowOff + x;
        final v = lum[idx];
        final mean = windowMean(x, y, radius);
        final delta = mean > brightThreshold ? brightDelta : normalDelta;
        if (v < mean - delta && v < maxDarkLuminance) {
          rawDark[idx] = 1;
        }
      }
    }
    return rawDark;
  }
}
