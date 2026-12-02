import 'dart:math' as math;
import 'dart:typed_data';

import '../models/scan_models.dart';

/// Statistics gathered during a single 8-connected BFS flood fill.
class ConnectedComponentStats {
  const ConnectedComponentStats({
    required this.count,
    required this.minX,
    required this.maxX,
    required this.minY,
    required this.maxY,
    required this.sumX,
    required this.sumY,
    required this.tl,
    required this.tr,
    required this.br,
    required this.bl,
  });

  final int count;
  final int minX;
  final int maxX;
  final int minY;
  final int maxY;
  final int sumX;
  final int sumY;
  final Point2D tl;
  final Point2D tr;
  final Point2D br;
  final Point2D bl;
}

/// Fast separable square dilation (`O(w * h)` regardless of `radius`).
Uint8List dilateSeparable({
  required Uint8List rawDark,
  required int width,
  required int height,
  required int radius,
}) {
  final r = radius;
  if (r <= 0 || width <= r * 2 || height <= r * 2) {
    return Uint8List(width * height);
  }

  final horiz = Uint8List(width * height);
  for (var y = r; y < height - r; y++) {
    final rowOff = y * width;
    var fillEnd = -1;
    for (var x = r; x < width - r; x++) {
      if (rawDark[rowOff + x] != 0) {
        final start = x - r > fillEnd + 1 ? x - r : fillEnd + 1;
        final end = x + r;
        for (var kx = start; kx <= end; kx++) {
          horiz[rowOff + kx] = 1;
        }
        fillEnd = end;
      }
    }
  }

  final dilated = Uint8List(width * height);
  for (var x = 0; x < width; x++) {
    var fillEnd = -1;
    for (var y = r; y < height - r; y++) {
      if (horiz[y * width + x] != 0) {
        final start = y - r > fillEnd + 1 ? y - r : fillEnd + 1;
        final end = y + r;
        for (var ky = start; ky <= end; ky++) {
          dilated[ky * width + x] = 1;
        }
        fillEnd = end;
      }
    }
  }

  return dilated;
}

/// Alloc-minimal 8-connected BFS scanner using flat `Int32List` queues and ROI-scoped visited maps.
abstract final class ConnectedComponentsScanner {
  static void scanRoi({
    required Uint8List mask,
    Uint8List? rawMask,
    required int width,
    required int height,
    required int rx0,
    required int ry0,
    required int rx1,
    required int ry1,
    int seedInset = 0,
    required void Function(
      ConnectedComponentStats stats,
      List<int> Function() takeRawPixels,
    )
    onComponent,
  }) {
    final clampedX0 = rx0.clamp(0, width - 1);
    final clampedX1 = rx1.clamp(0, width - 1);
    final clampedY0 = ry0.clamp(0, height - 1);
    final clampedY1 = ry1.clamp(0, height - 1);
    if (clampedX1 < clampedX0 || clampedY1 < clampedY0) return;

    final roiW = clampedX1 - clampedX0 + 1;
    final roiH = clampedY1 - clampedY0 + 1;
    final visited = Uint8List(roiW * roiH);
    final queue = Int32List(roiW * roiH);
    final rawScratch = rawMask != null ? Int32List(roiW * roiH) : null;

    final seedY0 = math.max(clampedY0, seedInset);
    final seedY1 = math.min(clampedY1, height - 1 - seedInset);
    final seedX0 = math.max(clampedX0, seedInset);
    final seedX1 = math.min(clampedX1, width - 1 - seedInset);

    for (var sy = seedY0; sy <= seedY1; sy++) {
      for (var sx = seedX0; sx <= seedX1; sx++) {
        final startIdx = sy * width + sx;
        final startLocal = (sy - clampedY0) * roiW + (sx - clampedX0);
        if (mask[startIdx] == 0 || visited[startLocal] == 1) continue;

        visited[startLocal] = 1;
        var qHead = 0;
        var qTail = 0;
        queue[qTail++] = startIdx;

        var count = 0;
        var rawCount = 0;
        var sumX = 0;
        var sumY = 0;
        var minX = sx;
        var maxX = sx;
        var minY = sy;
        var maxY = sy;

        var bestTL = sx + sy;
        var bestBR = sx + sy;
        var bestTR = sx - sy;
        var bestBL = sx - sy;
        var tlX = sx;
        var tlY = sy;
        var trX = sx;
        var trY = sy;
        var brX = sx;
        var brY = sy;
        var blX = sx;
        var blY = sy;

        while (qHead < qTail) {
          final idx = queue[qHead++];
          final cy = idx ~/ width;
          final cx = idx % width;
          count++;
          sumX += cx;
          sumY += cy;

          if (rawScratch != null && rawMask![idx] == 1) {
            rawScratch[rawCount++] = idx;
          }

          if (cx < minX) minX = cx;
          if (cx > maxX) maxX = cx;
          if (cy < minY) minY = cy;
          if (cy > maxY) maxY = cy;

          final sumXY = cx + cy;
          final diffXY = cx - cy;
          if (sumXY < bestTL) {
            bestTL = sumXY;
            tlX = cx;
            tlY = cy;
          }
          if (sumXY > bestBR) {
            bestBR = sumXY;
            brX = cx;
            brY = cy;
          }
          if (diffXY > bestTR) {
            bestTR = diffXY;
            trX = cx;
            trY = cy;
          }
          if (diffXY < bestBL) {
            bestBL = diffXY;
            blX = cx;
            blY = cy;
          }

          for (var dy = -1; dy <= 1; dy++) {
            final ny = cy + dy;
            if (ny < clampedY0 || ny > clampedY1) continue;
            final nRow = ny * width;
            final lRow = (ny - clampedY0) * roiW;
            for (var dx = -1; dx <= 1; dx++) {
              if (dx == 0 && dy == 0) continue;
              final nx = cx + dx;
              if (nx < clampedX0 || nx > clampedX1) continue;
              final nLocal = lRow + (nx - clampedX0);
              if (visited[nLocal] == 0) {
                final nIdx = nRow + nx;
                if (mask[nIdx] == 1) {
                  visited[nLocal] = 1;
                  queue[qTail++] = nIdx;
                }
              }
            }
          }
        }

        final stats = ConnectedComponentStats(
          count: count,
          minX: minX,
          maxX: maxX,
          minY: minY,
          maxY: maxY,
          sumX: sumX,
          sumY: sumY,
          tl: Point2D(tlX.toDouble(), tlY.toDouble()),
          tr: Point2D(trX.toDouble(), trY.toDouble()),
          br: Point2D(brX.toDouble(), brY.toDouble()),
          bl: Point2D(blX.toDouble(), blY.toDouble()),
        );

        final capturedCount = rawCount;
        onComponent(stats, () {
          if (rawScratch == null || capturedCount == 0) return const [];
          return rawScratch.sublist(0, capturedCount);
        });
      }
    }
  }
}
