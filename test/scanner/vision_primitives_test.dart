import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:photograde/features/scanner/models/scan_models.dart';
import 'package:photograde/features/scanner/shared/connected_components.dart';
import 'package:photograde/features/scanner/shared/geometry.dart';
import 'package:photograde/features/scanner/shared/integral_image.dart';
import 'package:photograde/features/scanner/shared/luminance_image.dart';

Uint8List _naiveDilate({
  required Uint8List rawDark,
  required int width,
  required int height,
  required int radius,
}) {
  final out = Uint8List(width * height);
  if (radius <= 0 || width <= radius * 2 || height <= radius * 2) {
    return out;
  }
  for (var y = radius; y < height - radius; y++) {
    for (var x = radius; x < width - radius; x++) {
      if (rawDark[y * width + x] != 0) {
        for (var ky = y - radius; ky <= y + radius; ky++) {
          for (var kx = x - radius; kx <= x + radius; kx++) {
            out[ky * width + kx] = 1;
          }
        }
      }
    }
  }
  return out;
}

void main() {
  group('LuminanceImage', () {
    test('rotateCw rotates 0, 90, 180, 270 accurately and validates degrees', () {
      // 3x2:
      // [1, 2, 3]
      // [4, 5, 6]
      final img = LuminanceImage(
        lum: Uint8List.fromList([1, 2, 3, 4, 5, 6]),
        width: 3,
        height: 2,
      );

      expect(identical(img.rotateCw(0), img), isTrue);

      final rot90 = img.rotateCw(90);
      expect(rot90.width, 2);
      expect(rot90.height, 3);
      expect(rot90.lum, [4, 1, 5, 2, 6, 3]);

      final rot180 = img.rotateCw(180);
      expect(rot180.width, 3);
      expect(rot180.height, 2);
      expect(rot180.lum, [6, 5, 4, 3, 2, 1]);

      final rot270 = img.rotateCw(270);
      expect(rot270.width, 2);
      expect(rot270.height, 3);
      expect(rot270.lum, [3, 6, 2, 5, 1, 4]);

      final fullTurn = img.rotateCw(90).rotateCw(90).rotateCw(90).rotateCw(90);
      expect(fullTurn.width, 3);
      expect(fullTurn.height, 2);
      expect(fullTurn.lum, img.lum);

      expect(() => img.rotateCw(45), throwsArgumentError);
    });

    test('blur3x3 applies 1-2-1 weighted interior Gaussian kernel', () {
      final raw = Uint8List(25);
      raw[12] = 160; // (2,2) impulse on 5x5 black canvas
      final img = LuminanceImage(lum: raw, width: 5, height: 5);
      final blurred = img.blur3x3();

      expect(blurred.lum[12], 40); // (160 * 4) >> 4
      expect(blurred.lum[11], 20); // (160 * 2) >> 4
      expect(blurred.lum[6], 10); // (160 * 1) >> 4
    });

    test('sampleRectPercentiles computes percentiles and handles empty rect', () {
      final vals = Uint8List.fromList(List.generate(100, (i) => i));
      final img = LuminanceImage(lum: vals, width: 10, height: 10);

      final stats = img.sampleRectPercentiles(
        x0: 0,
        y0: 0,
        x1: 9,
        y1: 9,
        stepX: 1,
        stepY: 1,
      );
      expect(stats.sampleCount, 100);
      expect(stats.p15, 15);
      expect(stats.p85, 85);

      final empty = img.sampleRectPercentiles(
        x0: 8,
        y0: 8,
        x1: 2,
        y1: 2,
        stepX: 1,
        stepY: 1,
      );
      expect(empty.sampleCount, 0);
    });
  });

  group('IntegralImage', () {
    test('windowMean matches naive brute-force window average', () {
      const w = 12;
      const h = 10;
      final lum = Uint8List.fromList(
        List.generate(w * h, (i) => (i * 17 + 23) % 256),
      );
      final integral = IntegralImage.fromLuminance(lum, w, h);

      for (final cy in [0, 3, 5, 9]) {
        for (final cx in [0, 4, 7, 11]) {
          const radius = 2;
          var sum = 0;
          var count = 0;
          for (var y = math.max(0, cy - radius); y <= math.min(h - 1, cy + radius); y++) {
            for (var x = math.max(0, cx - radius); x <= math.min(w - 1, cx + radius); x++) {
              sum += lum[y * w + x];
              count++;
            }
          }
          expect(integral.windowMean(cx, cy, radius), closeTo(sum / count, 1e-9));
        }
      }
    });

    test('buildAdaptiveDarkMask highlights dark ink spots and ignores maxDark cap', () {
      const w = 15;
      const h = 15;
      final lum = Uint8List.fromList(List.filled(w * h, 230));
      lum[7 * w + 7] = 60; // dark spot at center
      final integral = IntegralImage.fromLuminance(lum, w, h);

      final mask = integral.buildAdaptiveDarkMask(
        lum: lum,
        radius: 4,
        brightDelta: 20,
        normalDelta: 15,
      );
      expect(mask[7 * w + 7], 1);
      expect(mask[0], 0);
      expect(mask[7 * w + 5], 0);
    });
  });

  group('ConnectedComponents & dilateSeparable', () {
    test('dilateSeparable matches naive 2D dilation bit-for-bit for r=1 and r=2', () {
      const w = 24;
      const h = 20;
      final raw = Uint8List(w * h);
      final coords = [
        (1, 1),
        (5, 5),
        (6, 5),
        (12, 10),
        (15, 11),
        (21, 17),
        (22, 18),
      ];
      for (final (x, y) in coords) {
        raw[y * w + x] = 1;
      }

      for (final r in [1, 2]) {
        final fast = dilateSeparable(
          rawDark: raw,
          width: w,
          height: h,
          radius: r,
        );
        final naive = _naiveDilate(
          rawDark: raw,
          width: w,
          height: h,
          radius: r,
        );
        expect(fast, naive, reason: 'Mismatch at radius=$r');
      }

      expect(
        dilateSeparable(rawDark: raw, width: 4, height: 4, radius: 2),
        everyElement(0),
      );
    });

    test('ConnectedComponentsScanner.scanRoi isolates ROI components and rawMask', () {
      const w = 12;
      const h = 10;
      final mask = Uint8List(w * h);
      final rawMask = Uint8List(w * h);

      // Component A inside ROI [2..9, 1..8]: 2x2 raw pixels with dilated neighbor
      for (var y = 2; y <= 3; y++) {
        for (var x = 3; x <= 4; x++) {
          mask[y * w + x] = 1;
          rawMask[y * w + x] = 1;
        }
      }
      mask[2 * w + 5] = 1; // dilated pixel only in mask

      // Component B diagonal 8-connected inside ROI
      mask[6 * w + 7] = 1;
      mask[7 * w + 8] = 1;
      rawMask[6 * w + 7] = 1;
      rawMask[7 * w + 8] = 1;

      // Noise outside ROI
      mask[0] = 1;
      rawMask[0] = 1;

      final found = <({ConnectedComponentStats stats, List<int> rawPixels})>[];
      ConnectedComponentsScanner.scanRoi(
        mask: mask,
        rawMask: rawMask,
        width: w,
        height: h,
        rx0: 2,
        ry0: 1,
        rx1: 9,
        ry1: 8,
        onComponent: (stats, takeRawPixels) {
          found.add((stats: stats, rawPixels: takeRawPixels()));
        },
      );

      expect(found.length, 2);
      expect(found[0].stats.count, 5);
      expect(found[0].stats.minX, 3);
      expect(found[0].stats.maxX, 5);
      expect(found[0].rawPixels.length, 4);

      expect(found[1].stats.count, 2);
      expect(found[1].stats.tl, const Point2D(7, 6));
      expect(found[1].stats.br, const Point2D(8, 7));
      expect(found[1].rawPixels, containsAll([6 * w + 7, 7 * w + 8]));
    });
  });

  group('Geometry helpers', () {
    test('Quad2D validates convexity, balances, and vertex count', () {
      final rect = Quad2D(const [
        Point2D(0, 0),
        Point2D(100, 0),
        Point2D(100, 200),
        Point2D(0, 200),
      ]);
      expect(rect.isConvex, isTrue);
      expect(rect.widthBalance, closeTo(1.0, 1e-9));
      expect(rect.heightBalance, closeTo(1.0, 1e-9));
      expect(rect.boundingBox.maxY, 200);

      final ccw = Quad2D(const [
        Point2D(0, 0),
        Point2D(0, 200),
        Point2D(100, 200),
        Point2D(100, 0),
      ]);
      expect(ccw.isConvex, isTrue);

      final bowtie = Quad2D(const [
        Point2D(0, 0),
        Point2D(100, 100),
        Point2D(100, 0),
        Point2D(0, 100),
      ]);
      expect(bowtie.isConvex, isFalse);

      expect(() => Quad2D(const [Point2D(0, 0)]), throwsArgumentError);
    });

    test('robust horizontal & vertical line fitting trims outliers and intersects cleanly', () {
      // Horizontal line y = 0.5x + 10 plus 2 outliers
      final hPts = [
        for (var i = 0; i < 8; i++) Point2D(i * 10.0, 5.0 * i + 10.0),
        const Point2D(25, 200),
        const Point2D(55, -150),
      ];
      final hLine = fitRobustHorizontalLine(hPts);
      expect(hLine, isNotNull);
      expect(hLine!.slope, closeTo(0.5, 1e-3));
      expect(hLine.intercept, closeTo(10.0, 1e-2));

      // Vertical line x = 40
      final vPts = [
        for (var i = 0; i < 8; i++) Point2D(40.0, i * 15.0),
        const Point2D(120, 45),
      ];
      final vLine = fitRobustVerticalLine(vPts);
      expect(vLine, isNotNull);
      expect(vLine!.slope, closeTo(0.0, 1e-3));
      expect(vLine.intercept, closeTo(40.0, 1e-2));

      final hit = intersectVerticalHorizontal(vLine, hLine);
      expect(hit, isNotNull);
      expect(hit!.x, closeTo(40.0, 1e-2));
      expect(hit.y, closeTo(30.0, 1e-2));
    });
  });
}
