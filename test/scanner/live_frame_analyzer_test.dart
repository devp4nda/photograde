import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:photograde/features/scanner/bordered/live_frame_analyzer.dart';
import 'package:photograde/features/scanner/models/scan_models.dart';

void main() {
  List<List<Point2D>> makeWellFramedQuads({int w = 600, int h = 800}) {
    return [
      [
        Point2D(w * 0.10, h * 0.15),
        Point2D(w * 0.45, h * 0.15),
        Point2D(w * 0.45, h * 0.85),
        Point2D(w * 0.10, h * 0.85),
      ],
      [
        Point2D(w * 0.55, h * 0.15),
        Point2D(w * 0.90, h * 0.15),
        Point2D(w * 0.90, h * 0.85),
        Point2D(w * 0.55, h * 0.85),
      ],
    ];
  }

  group('LiveFrameAnalyzer gates', () {
    test('evaluateFraming distinguishes well-framed, too small, and cropped quads', () {
      const w = 600;
      const h = 800;

      final good = LiveFrameAnalyzer.evaluateFraming(
        quads: makeWellFramedQuads(w: w, h: h),
        w: w,
        h: h,
      );
      expect(good.isWellFramed, isTrue);
      expect(good.uncropped, isTrue);

      final tooSmall = LiveFrameAnalyzer.evaluateFraming(
        quads: const [
          [
            Point2D(220, 320),
            Point2D(280, 320),
            Point2D(280, 420),
            Point2D(220, 420),
          ],
        ],
        w: w,
        h: h,
      );
      expect(tooSmall.isWellFramed, isFalse);
      expect(tooSmall.uncropped, isTrue);

      final cropped = LiveFrameAnalyzer.evaluateFraming(
        quads: [
          const [
            Point2D(1, 120),
            Point2D(260, 120),
            Point2D(260, 680),
            Point2D(1, 680),
          ],
          const [
            Point2D(300, 120),
            Point2D(598, 120),
            Point2D(598, 680),
            Point2D(300, 680),
          ],
        ],
        w: w,
        h: h,
      );
      expect(cropped.isWellFramed, isFalse);
      expect(cropped.uncropped, isFalse);
    });

    test('evaluateFlatness rejects keystone distortion and excessive tilt', () {
      expect(
        LiveFrameAnalyzer.evaluateFlatness(quads: makeWellFramedQuads()),
        isTrue,
      );

      final keystoned = [
        const [
          Point2D(100, 100),
          Point2D(200, 100),
          Point2D(320, 500),
          Point2D(40, 500),
        ],
      ];
      expect(LiveFrameAnalyzer.evaluateFlatness(quads: keystoned), isFalse);

      final tilted = [
        const [
          Point2D(100, 100),
          Point2D(250, 100),
          Point2D(350, 450),
          Point2D(200, 450),
        ],
      ];
      expect(LiveFrameAnalyzer.evaluateFlatness(quads: tilted), isFalse);
    });

    test('evaluateLightingUniformity flags dim frames and uneven column shadows', () {
      const w = 200;
      const h = 200;
      final quads = makeWellFramedQuads(w: w, h: h);

      final evenBright = Uint8List.fromList(List.filled(w * h, 225));
      expect(
        LiveFrameAnalyzer.evaluateLightingUniformity(
          lum: evenBright,
          w: w,
          h: h,
          quads: quads,
        ),
        isTrue,
      );

      final tooDim = Uint8List.fromList(List.filled(w * h, 85));
      expect(
        LiveFrameAnalyzer.evaluateLightingUniformity(
          lum: tooDim,
          w: w,
          h: h,
          quads: quads,
        ),
        isFalse,
      );

      final shadowedHalf = Uint8List(w * h);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          shadowedHalf[y * w + x] = x < w ~/ 2 ? 235 : 130;
        }
      }
      expect(
        LiveFrameAnalyzer.evaluateLightingUniformity(
          lum: shadowedHalf,
          w: w,
          h: h,
          quads: quads,
        ),
        isFalse,
      );
    });

    test('buildGuidanceMessage prioritizes gates cleanly', () {
      expect(
        LiveFrameAnalyzer.buildGuidanceMessage(
          isWellFramed: false,
          uncropped: true,
          isFlat: true,
          isEvenlyLit: true,
          isSharp: true,
        ),
        contains('closer'),
      );
      expect(
        LiveFrameAnalyzer.buildGuidanceMessage(
          isWellFramed: false,
          uncropped: false,
          isFlat: true,
          isEvenlyLit: true,
          isSharp: true,
        ),
        contains('uncropped'),
      );
      expect(
        LiveFrameAnalyzer.buildGuidanceMessage(
          isWellFramed: true,
          uncropped: true,
          isFlat: false,
          isEvenlyLit: true,
          isSharp: true,
        ),
        contains('flatter'),
      );
      expect(
        LiveFrameAnalyzer.buildGuidanceMessage(
          isWellFramed: true,
          uncropped: true,
          isFlat: true,
          isEvenlyLit: false,
          isSharp: true,
        ),
        contains('shadows'),
      );
      expect(
        LiveFrameAnalyzer.buildGuidanceMessage(
          isWellFramed: true,
          uncropped: true,
          isFlat: true,
          isEvenlyLit: true,
          isSharp: false,
        ),
        contains('focus'),
      );
      expect(
        LiveFrameAnalyzer.buildGuidanceMessage(
          isWellFramed: true,
          uncropped: true,
          isFlat: true,
          isEvenlyLit: true,
          isSharp: true,
        ),
        contains('Locked on'),
      );
    });

    test('analyzeGrayscaleBufferSync guards tiny or truncated buffers safely', () {
      final tiny = LiveFrameAnalyzer.analyzeGrayscaleBufferSync(
        lum: Uint8List(4),
        w: 2,
        h: 2,
        expectedColumns: 3,
      );
      expect(tiny.detectedColumns, 0);
      expect(tiny.isReadyToCapture, isFalse);

      final truncated = LiveFrameAnalyzer.analyzeGrayscaleBufferSync(
        lum: Uint8List(10),
        w: 100,
        h: 100,
        expectedColumns: 3,
      );
      expect(truncated.detectedColumns, 0);
      expect(truncated.isReadyToCapture, isFalse);
    });

    test('downsampleAndOrientYPlane handles 1-bpp Y-plane and 4-bpp BGRA8888 with rotation', () {
      // 4x2 grayscale buffer rotating 90 deg CW -> 2x4 upright
      final yPlane = Uint8List.fromList([
        10, 20, 30, 40,
        50, 60, 70, 80,
      ]);
      final dsY = LiveFrameAnalyzer.downsampleAndOrientYPlane(
        yBytes: yPlane,
        srcWidth: 4,
        srcHeight: 2,
        bytesPerRow: 4,
        bytesPerPixel: 1,
        sensorOrientation: 90,
        targetMaxDim: 10,
      );
      expect(dsY.w, 2);
      expect(dsY.h, 4);
      // 90 deg CW: (dx=0, dy=0) -> ox=1, oy=0 => value 10; (dx=0, dy=1) -> ox=0, oy=0 => value 50
      expect(dsY.avgLum[0], 50);
      expect(dsY.avgLum[1], 10);
      expect(dsY.minLum[0], 50);

      // 2x2 BGRA8888 buffer (all pure green: B=0, G=200, R=0, A=255 -> round(0.587 * 200) = 117)
      final bgra = Uint8List(2 * 2 * 4);
      for (var i = 0; i < 4; i++) {
        bgra[i * 4 + 0] = 0;
        bgra[i * 4 + 1] = 200;
        bgra[i * 4 + 2] = 0;
        bgra[i * 4 + 3] = 255;
      }
      final dsBgra = LiveFrameAnalyzer.downsampleAndOrientYPlane(
        yBytes: bgra,
        srcWidth: 2,
        srcHeight: 2,
        bytesPerRow: 8,
        bytesPerPixel: 4,
        sensorOrientation: 0,
        targetMaxDim: 10,
      );
      expect(dsBgra.w, 2);
      expect(dsBgra.h, 2);
      expect(dsBgra.avgLum, everyElement(117));
      expect(dsBgra.minLum, everyElement(117));
    });
  });
}
