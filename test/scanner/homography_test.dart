import 'package:flutter_test/flutter_test.dart';
import 'package:photograde/features/scanner/omr/homography.dart';
import 'package:photograde/features/scanner/omr/omr_models.dart';

void main() {
  group('ProjectiveHomography', () {
    test('maps unit square corners identically', () {
      const dst = [
        Point2D(0, 0),
        Point2D(1, 0),
        Point2D(1, 1),
        Point2D(0, 1),
      ];
      final h = ProjectiveHomography.fromUnitSquare(dst);

      expect(h.transform(0, 0).x, closeTo(0, 1e-6));
      expect(h.transform(0, 0).y, closeTo(0, 1e-6));
      expect(h.transform(1, 0).x, closeTo(1, 1e-6));
      expect(h.transform(1, 0).y, closeTo(0, 1e-6));
      expect(h.transform(1, 1).x, closeTo(1, 1e-6));
      expect(h.transform(1, 1).y, closeTo(1, 1e-6));
      expect(h.transform(0, 1).x, closeTo(0, 1e-6));
      expect(h.transform(0, 1).y, closeTo(1, 1e-6));
      expect(h.transform(0.25, 0.75).x, closeTo(0.25, 1e-6));
      expect(h.transform(0.25, 0.75).y, closeTo(0.75, 1e-6));
    });

    test('maps affine parallelogram corners and interior exactly', () {
      const dst = [
        Point2D(10, 20),
        Point2D(110, 25),
        Point2D(120, 225),
        Point2D(20, 220),
      ];
      final h = ProjectiveHomography.fromUnitSquare(dst);

      final corners = [
        h.transform(0, 0),
        h.transform(1, 0),
        h.transform(1, 1),
        h.transform(0, 1),
      ];
      for (var i = 0; i < 4; i++) {
        expect(corners[i].x, closeTo(dst[i].x, 1e-5));
        expect(corners[i].y, closeTo(dst[i].y, 1e-5));
      }

      final center = h.transform(0.5, 0.5);
      expect(center.x, closeTo(65.0, 1e-5));
      expect(center.y, closeTo(122.5, 1e-5));
    });

    test('maps perspective trapezoid corners cleanly without NaN', () {
      const dst = [
        Point2D(100, 100),
        Point2D(300, 110),
        Point2D(360, 500),
        Point2D(40, 510),
      ];
      final h = ProjectiveHomography.fromUnitSquare(dst);

      final uvCorners = const [
        (0.0, 0.0),
        (1.0, 0.0),
        (1.0, 1.0),
        (0.0, 1.0),
      ];
      for (var i = 0; i < 4; i++) {
        final mapped = h.transform(uvCorners[i].$1, uvCorners[i].$2);
        expect(mapped.x, closeTo(dst[i].x, 1e-4));
        expect(mapped.y, closeTo(dst[i].y, 1e-4));
      }

      for (var v = 0.1; v <= 0.9; v += 0.2) {
        for (var u = 0.1; u <= 0.9; u += 0.2) {
          final p = h.transform(u, v);
          expect(p.x.isFinite, isTrue);
          expect(p.y.isFinite, isTrue);
          expect(p.x, greaterThan(40));
          expect(p.x, lessThan(360));
          expect(p.y, greaterThan(100));
          expect(p.y, lessThan(510));
        }
      }
    });

    test('throws ArgumentError when point count is not 4', () {
      expect(
        () => ProjectiveHomography.fromUnitSquare(const [
          Point2D(0, 0),
          Point2D(1, 0),
          Point2D(1, 1),
        ]),
        throwsArgumentError,
      );
    });

    test('throws DegenerateHomographyException for collinear or collapsed quad', () {
      expect(
        () => ProjectiveHomography.fromUnitSquare(const [
          Point2D(0, 0),
          Point2D(10, 10),
          Point2D(20, 20),
          Point2D(30, 30),
        ]),
        throwsA(
          allOf(
            isA<DegenerateHomographyException>(),
            isA<OmrScanException>(),
          ),
        ),
      );

      expect(
        () => ProjectiveHomography.fromUnitSquare(const [
          Point2D(10, 10),
          Point2D(10, 10),
          Point2D(50, 50),
          Point2D(10, 50),
        ]),
        throwsA(isA<DegenerateHomographyException>()),
      );
    });
  });
}
