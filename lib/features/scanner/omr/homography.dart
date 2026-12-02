import 'omr_models.dart';

/// 2D projective homography `H` mapping normalized `(u, v)` -> image `(x, y)`.
class ProjectiveHomography {
  const ProjectiveHomography._(
    this._a,
    this._b,
    this._c,
    this._d,
    this._e,
    this._f,
    this._g,
    this._h,
  );

  final double _a;
  final double _b;
  final double _c;
  final double _d;
  final double _e;
  final double _f;
  final double _g;
  final double _h;

  /// Computes Heckbert's closed-form projective mapping from the unit square
  /// `(0,0)->dst[0]`, `(1,0)->dst[1]`, `(1,1)->dst[2]`, `(0,1)->dst[3]`.
  static ProjectiveHomography fromUnitSquare(List<Point2D> dst) {
    if (dst.length != 4) {
      throw ArgumentError('Expected exactly 4 destination points');
    }

    final p0 = dst[0];
    final p1 = dst[1];
    final p2 = dst[2];
    final p3 = dst[3];

    final dx1 = p1.x - p2.x;
    final dy1 = p1.y - p2.y;
    final dx2 = p3.x - p2.x;
    final dy2 = p3.y - p2.y;
    final dx3 = p0.x - p1.x + p2.x - p3.x;
    final dy3 = p0.y - p1.y + p2.y - p3.y;

    final det = dx1 * dy2 - dx2 * dy1;
    if (!det.isFinite || det.abs() < 1e-12) {
      throw const DegenerateHomographyException();
    }

    final g = (dx3 * dy2 - dx2 * dy3) / det;
    final h = (dx1 * dy3 - dx3 * dy1) / det;
    if (!g.isFinite ||
        !h.isFinite ||
        (1.0 + g).abs() < 1e-9 ||
        (1.0 + h).abs() < 1e-9 ||
        (1.0 + g + h).abs() < 1e-9) {
      throw const DegenerateHomographyException();
    }

    final a = p1.x - p0.x + g * p1.x;
    final b = p3.x - p0.x + h * p3.x;
    final c = p0.x;
    final d = p1.y - p0.y + g * p1.y;
    final e = p3.y - p0.y + h * p3.y;
    final f = p0.y;

    return ProjectiveHomography._(a, b, c, d, e, f, g, h);
  }

  Point2D transform(double u, double v) {
    final denom = _g * u + _h * v + 1.0;
    if (denom.abs() < 1e-9) return const Point2D(0, 0);
    return Point2D(
      (_a * u + _b * v + _c) / denom,
      (_d * u + _e * v + _f) / denom,
    );
  }
}
