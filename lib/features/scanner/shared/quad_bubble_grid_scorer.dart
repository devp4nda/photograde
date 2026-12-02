import 'dart:math' as math;

import '../../../core/models/enums.dart';
import '../bordered/bordered_scanner_config.dart';
import '../bordered/bubble_photometry_sampler.dart';
import '../bordered/column_grid_aligner.dart';
import '../bordered/self_calibrated_row_classifier.dart';
import '../models/scan_models.dart';
import '../omr/homography.dart';
import '../shared/geometry.dart';
import '../shared/luminance_image.dart';

/// Shared quad-to-bubble photometry & self-calibrated classification scorer
/// used by both [BorderedColumnScannerEngine] and [CalibratedGridScannerEngine].
abstract final class QuadBubbleGridScorer {
  static OmrScanResult scanColumnQuads({
    required LuminanceImage image,
    required List<List<Point2D>> columnQuadsPx,
    required int totalItems,
    required int rowsPerColumn,
    required int choiceCount,
    required bool autoRefineGrid,
    BorderedScannerConfig config = const BorderedScannerConfig(),
  }) {
    final lum = image.lum;
    final w = image.width;
    final h = image.height;
    final gridCfg = config.gridLayout;
    final activeChoices = AnswerChoice.forCount(choiceCount);
    final rawRows = <RawRowMeasurement>[];

    for (var colIdx = 0; colIdx < columnQuadsPx.length; colIdx++) {
      final startQ = colIdx * rowsPerColumn + 1;
      if (startQ > totalItems) break;

      final quadCorners = columnQuadsPx[colIdx];
      final quad = Quad2D(quadCorners);
      final homography = ProjectiveHomography.fromUnitSquare(quadCorners);

      final boxW = quad.avgWidth;
      final boxH = quad.avgHeight;

      final grid = autoRefineGrid
          ? ColumnGridAligner.fitRowAndChoiceGrid(
              lum: lum,
              w: w,
              h: h,
              homography: homography,
              rowsPerColumn: rowsPerColumn,
              choiceCount: activeChoices.length,
              config: gridCfg,
            )
          : (
              u0: gridCfg.defaultU0,
              du: gridCfg.defaultDuSpan / math.max(1, activeChoices.length - 1),
              v0: gridCfg.defaultV0,
              dv: gridCfg.defaultDvSpan / math.max(1, rowsPerColumn - 1),
            );

      final rowVs = autoRefineGrid
          ? ColumnGridAligner.refineRowCentersV(
              lum: lum,
              w: w,
              h: h,
              homography: homography,
              grid: grid,
              rowsPerColumn: rowsPerColumn,
              choiceCount: activeChoices.length,
              config: gridCfg,
            )
          : [for (var r = 0; r < rowsPerColumn; r++) grid.v0 + r * grid.dv];

      final radiusX = (grid.du * 0.34) * boxW;
      final radiusY = (grid.dv * 0.32) * boxH;

      final endQ = math.min(totalItems, (colIdx + 1) * rowsPerColumn);
      for (var q = startQ; q <= endQ; q++) {
        final row = q - startQ;
        final v = rowVs[row];

        final fillScores = <AnswerChoice, double>{};
        final crossOutScores = <AnswerChoice, double>{};
        final bubbleCenters = <AnswerChoice, Point2D>{};

        for (var c = 0; c < activeChoices.length; c++) {
          final choice = activeChoices[c];
          final u = grid.u0 + c * grid.du;
          final predictedCenter = homography.transform(u, v);

          final localBg = BubblePhotometrySampler.estimateBubbleLocalBg(
            lum: lum,
            w: w,
            h: h,
            homography: homography,
            u: u,
            v: v,
            du: grid.du,
            dv: grid.dv,
          );

          final metrics = BubblePhotometrySampler.recenterAndMeasureBubble(
            lum: lum,
            w: w,
            h: h,
            cx0: predictedCenter.x,
            cy0: predictedCenter.y,
            rx: math.max(3.0, radiusX),
            ry: math.max(2.5, radiusY),
            paperBgLum: localBg,
            allowTopDiag: row > 0,
            allowBottomDiag: row < rowsPerColumn - 1,
            enableRecenter: autoRefineGrid,
            config: config.bubbleMeasurement,
          );

          fillScores[choice] = metrics.fill;
          crossOutScores[choice] = metrics.crossOut;
          bubbleCenters[choice] = Point2D(
            (metrics.cx / w).clamp(0.0, 1.0),
            (metrics.cy / h).clamp(0.0, 1.0),
          );
        }

        rawRows.add(
          RawRowMeasurement(
            questionNumber: q,
            fillScores: fillScores,
            crossOutScores: crossOutScores,
            bubbleCenters: bubbleCenters,
          ),
        );
      }
    }

    final items = SelfCalibratedRowClassifier.classifyAll(
      rawRows,
      config: config.classification,
    );

    final firstQuad = columnQuadsPx.first;
    final lastQuad = columnQuadsPx.last;
    return OmrScanResult(
      templateType: OmrTemplateType.bestFitForCount(totalItems),
      items: items,
      fiducialCornersNormalized: [
        Point2D(firstQuad[0].x / w, firstQuad[0].y / h),
        Point2D(lastQuad[1].x / w, lastQuad[1].y / h),
        Point2D(lastQuad[2].x / w, lastQuad[2].y / h),
        Point2D(firstQuad[3].x / w, firstQuad[3].y / h),
      ],
      imageWidth: w,
      imageHeight: h,
    );
  }
}
