import 'dart:math' as math;
import 'dart:typed_data';

import '../omr/homography.dart';
import 'bordered_scanner_config.dart';

typedef ColumnGridGeometry = ({double u0, double du, double v0, double dv});

/// Fits bubble row and choice grids inside a column homography and tracks row curvature.
abstract final class ColumnGridAligner {
  static ColumnGridGeometry fitRowAndChoiceGrid({
    required Uint8List lum,
    required int w,
    required int h,
    required ProjectiveHomography homography,
    required int rowsPerColumn,
    required int choiceCount,
    ColumnGridLayoutConfig config = const ColumnGridLayoutConfig(),
  }) {
    final vSteps = config.vProfileSteps;
    final vProfile = List<double>.filled(vSteps, 0);
    const uSamples = 24;
    final sampleVals = List<int>.filled(uSamples, 255);

    for (var i = 0; i < vSteps; i++) {
      final v = 0.015 + (i / (vSteps - 1)) * 0.97;
      for (var j = 0; j < uSamples; j++) {
        final u = 0.25 + (j / (uSamples - 1)) * 0.68;
        final pt = homography.transform(u, v);
        final px = pt.x.round().clamp(0, w - 1);
        final py = pt.y.round().clamp(0, h - 1);
        sampleVals[j] = lum[py * w + px];
      }
      sampleVals.sort();
      final rowWhite = sampleVals[(sampleVals.length * 0.85).floor()].toDouble();
      var darkness = 0.0;
      for (final val in sampleVals) {
        darkness += math.min(42.0, math.max(0.0, rowWhite - val));
      }
      vProfile[i] = darkness / uSamples;
    }

    double sampleVProfile(double v) {
      final t = ((v - 0.015) / 0.97) * (vSteps - 1);
      final idx = t.round().clamp(0, vSteps - 1);
      return vProfile[idx];
    }

    var bestV0 = config.defaultV0;
    final nomDv = config.defaultDvSpan / math.max(1, rowsPerColumn - 1);
    var bestDv = nomDv;
    var bestVScore = -1e9;

    for (var v0 = 0.032; v0 <= 0.068; v0 += 0.002) {
      for (var dv = nomDv * 0.95; dv <= nomDv * 1.05; dv += 0.0005) {
        if (v0 + (rowsPerColumn - 1) * dv > 0.98) continue;
        var score = 0.0;
        for (var r = 0; r < rowsPerColumn; r++) {
          final v = v0 + r * dv;
          score += sampleVProfile(v);
          if (r < rowsPerColumn - 1) {
            score -= sampleVProfile(v + dv * 0.5) * 0.65;
          }
        }
        final priorPenalty =
            ((v0 - config.defaultV0).abs() * 12.0) + ((dv - nomDv).abs() * 180.0);
        score -= priorPenalty;

        if (score > bestVScore) {
          bestVScore = score;
          bestV0 = v0;
          bestDv = dv;
        }
      }
    }

    final uSteps = config.uProfileSteps;
    final uProfile = List<double>.filled(uSteps, 0);
    final segSampleBuf = List<int>.filled(8, 255);

    final rowUWhites = List<List<double>>.generate(rowsPerColumn, (r) {
      final v = bestV0 + r * bestDv;
      final segWhites = List<double>.filled(4, 240.0);
      for (var seg = 0; seg < 4; seg++) {
        final uA = 0.16 + seg * 0.20;
        for (var k = 0; k < 8; k++) {
          final u = uA + (k / 7.0) * 0.21;
          final pt = homography.transform(u, v);
          final px = pt.x.round().clamp(0, w - 1);
          final py = pt.y.round().clamp(0, h - 1);
          segSampleBuf[k] = lum[py * w + px];
        }
        segSampleBuf.sort();
        segWhites[seg] = segSampleBuf[(8 * 0.85).floor()].toDouble();
      }
      return segWhites;
    });

    for (var i = 0; i < uSteps; i++) {
      final u = 0.16 + (i / (uSteps - 1)) * 0.81;
      final segIdx = (((u - 0.16) / 0.81) * 3.99).floor().clamp(0, 3);
      var darkness = 0.0;
      for (var r = 0; r < rowsPerColumn; r++) {
        final v = bestV0 + r * bestDv;
        final white = rowUWhites[r][segIdx];
        var rowDark = 0.0;
        for (final dvOff in const [-0.004, 0.0, 0.004]) {
          final pt = homography.transform(u, (v + dvOff).clamp(0.01, 0.99));
          final px = pt.x.round().clamp(0, w - 1);
          final py = pt.y.round().clamp(0, h - 1);
          rowDark += math.min(42.0, math.max(0.0, white - lum[py * w + px]));
        }
        darkness += rowDark / 3.0;
      }
      uProfile[i] = darkness / rowsPerColumn;
    }

    double sampleUProfile(double u) {
      final t = ((u - 0.16) / 0.81) * (uSteps - 1);
      final idx = t.round().clamp(0, uSteps - 1);
      return uProfile[idx];
    }

    var bestU0 = config.refinedDefaultU0;
    final nomDu =
        (choiceCount == 5 ? config.fiveChoiceDuSpan : config.fourChoiceDuSpan) /
        math.max(1, choiceCount - 1);
    var bestDu = nomDu;
    var bestUScore = -1e9;

    for (var u0 = 0.255; u0 <= 0.315; u0 += 0.003) {
      for (var du = nomDu * 0.91; du <= nomDu * 1.09; du += 0.0025) {
        final uLast = u0 + (choiceCount - 1) * du;
        if (uLast < 0.78 || uLast > 0.915) continue;
        var score = 0.0;
        for (var c = 0; c < choiceCount; c++) {
          final u = u0 + c * du;
          score += sampleUProfile(u);
          if (c < choiceCount - 1) {
            score -= sampleUProfile(u + du * 0.5) * 0.75;
          }
        }
        score -=
            ((u0 - config.refinedDefaultU0).abs() * 14.0) +
            ((du - nomDu).abs() * 40.0);

        if (score > bestUScore) {
          bestUScore = score;
          bestU0 = u0;
          bestDu = du;
        }
      }
    }

    return (u0: bestU0, du: bestDu, v0: bestV0, dv: bestDv);
  }

  /// Tracks smooth row-by-row vertical curvature across a column.
  static List<double> refineRowCentersV({
    required Uint8List lum,
    required int w,
    required int h,
    required ProjectiveHomography homography,
    required ColumnGridGeometry grid,
    required int rowsPerColumn,
    required int choiceCount,
    ColumnGridLayoutConfig config = const ColumnGridLayoutConfig(),
  }) {
    final rawDeltas = List<double>.filled(rowsPerColumn, 0.0);
    final maxShift = grid.dv * config.rowCenterMaxShiftFraction;

    for (var r = 0; r < rowsPerColumn; r++) {
      final vBase = grid.v0 + r * grid.dv;
      var bestOff = 0.0;
      var bestScore = -1e9;

      for (var step = -3; step <= 3; step++) {
        final off = (step / 3.0) * maxShift;
        final vCand = (vBase + off).clamp(0.012, 0.988);

        var score = 0.0;
        for (var c = 0; c < choiceCount; c++) {
          final u = grid.u0 + c * grid.du;
          final ptC = homography.transform(u, vCand);
          final cx = ptC.x.round().clamp(0, w - 1);
          final cy = ptC.y.round().clamp(0, h - 1);

          final vGap = (vCand + (r < rowsPerColumn - 1 ? 0.5 : -0.5) * grid.dv)
              .clamp(0.005, 0.995);
          final ptG = homography.transform(u, vGap);
          final gx = ptG.x.round().clamp(0, w - 1);
          final gy = ptG.y.round().clamp(0, h - 1);

          final contrast = math.min(
            38.0,
            math.max(0.0, (lum[gy * w + gx] - lum[cy * w + cx]).toDouble()),
          );
          score += contrast;
        }
        score -= step.abs() * 1.2;
        if (score > bestScore) {
          bestScore = score;
          bestOff = off;
        }
      }
      rawDeltas[r] = bestOff;
    }

    final refinedVs = List<double>.filled(rowsPerColumn, 0.0);
    for (var r = 0; r < rowsPerColumn; r++) {
      final prev = r > 0 ? rawDeltas[r - 1] : rawDeltas[r];
      final next = r < rowsPerColumn - 1 ? rawDeltas[r + 1] : rawDeltas[r];
      final smoothDelta = prev * 0.25 + rawDeltas[r] * 0.50 + next * 0.25;
      refinedVs[r] = (grid.v0 + r * grid.dv + smoothDelta).clamp(0.01, 0.99);
    }
    return refinedVs;
  }
}
