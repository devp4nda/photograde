import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import '../calibrated/calibrated_grid_scanner.dart';
import '../calibrated/grid_calibration_model.dart';
import '../omr/omr_models.dart';
import '../shared/luminance_image.dart';
import '../shared/quad_bubble_grid_scorer.dart';
import 'bordered_column_box_detector.dart';
import 'bordered_scanner_config.dart';

/// Orchestrates offline scanning of pre-printed bordered-column bubble sheets
/// (`3×20`, `5×20`, etc.) with 90°/180° auto-orientation and self-calibrating classification.
class BorderedColumnScannerEngine {
  static Future<OmrScanResult> scanBytes({
    required Uint8List imageBytes,
    required int totalItems,
    int columns = 3,
    int rowsPerColumn = 20,
    int choiceCount = 5,
    BorderedScannerConfig config = const BorderedScannerConfig(),
  }) {
    return Isolate.run(
      () => scanBytesSync(
        imageBytes: imageBytes,
        totalItems: totalItems,
        columns: columns,
        rowsPerColumn: rowsPerColumn,
        choiceCount: choiceCount,
        config: config,
      ),
    );
  }

  static OmrScanResult scanBytesSync({
    required Uint8List imageBytes,
    required int totalItems,
    int columns = 3,
    int rowsPerColumn = 20,
    int choiceCount = 5,
    BorderedScannerConfig config = const BorderedScannerConfig(),
  }) {
    final prep = LuminanceImage.fromEncodedBytes(imageBytes);
    return scanLuminance(
      prep,
      totalItems: totalItems,
      columns: columns,
      rowsPerColumn: rowsPerColumn,
      choiceCount: choiceCount,
      config: config,
    );
  }

  /// Scans an already-decoded upright [LuminanceImage] (shared with [SmartSheetScanner] fallback).
  static OmrScanResult scanLuminance(
    LuminanceImage prep, {
    required int totalItems,
    int columns = 3,
    int rowsPerColumn = 20,
    int choiceCount = 5,
    BorderedScannerConfig config = const BorderedScannerConfig(),
  }) {
    final neededColumns = ((totalItems - 1) ~/ rowsPerColumn) + 1;
    final expectedCols = math.max(columns, neededColumns);

    final oriented = BorderedColumnBoxDetector.detectBoxesWithAutoOrientation(
      image: prep,
      expectedColumns: expectedCols,
      neededColumns: neededColumns,
      config: config.boxDetection,
    );

    if (oriented.boxes.length < neededColumns) {
      throw OmrScanException(
        'Detected ${oriented.boxes.length} of $neededColumns answer column boxes. '
        'Make sure all column borders are inside the frame and evenly lit.',
      );
    }

    final result = QuadBubbleGridScorer.scanColumnQuads(
      image: oriented.image,
      columnQuadsPx: oriented.boxes
          .take(neededColumns)
          .map((b) => b.corners)
          .toList(),
      totalItems: totalItems,
      rowsPerColumn: rowsPerColumn,
      choiceCount: choiceCount,
      autoRefineGrid: true,
      config: config,
    );

    if (oriented.rotationCw == 0) {
      return result;
    }

    return OmrScanResult(
      templateType: result.templateType,
      items: result.items
          .map(
            (item) => DetectedOmrItem(
              questionNumber: item.questionNumber,
              detectedChoice: item.detectedChoice,
              status: item.status,
              confidence: item.confidence,
              fillScores: item.fillScores,
              crossOutScores: item.crossOutScores,
              bubbleCenters: {
                for (final e in item.bubbleCenters.entries)
                  e.key: e.value.unrotateNormalized(oriented.rotationCw),
              },
              hasErasure: item.hasErasure,
            ),
          )
          .toList(),
      fiducialCornersNormalized: result.fiducialCornersNormalized
          .map((pt) => pt.unrotateNormalized(oriented.rotationCw))
          .toList(),
      imageWidth: prep.width,
      imageHeight: prep.height,
    );
  }

  /// Fast box detector on an already-grayscale buffer (used by live camera preview).
  /// Returns quads `[TL, TR, BR, BL]` in pixel coordinates of `(lum, w, h)`.
  static List<List<Point2D>> detectColumnQuadsFromLuminance({
    required Uint8List lum,
    required int w,
    required int h,
    required int expectedColumns,
  }) {
    final boxes = BorderedColumnBoxDetector.detectBoxes(
      image: LuminanceImage(lum: lum, width: w, height: h),
      expectedColumns: expectedColumns,
      neededColumns: expectedColumns,
    );
    return boxes.map((b) => b.corners).toList();
  }

  /// Delegates to [CalibratedGridScannerEngine] for callers using legacy entrypoint.
  static OmrScanResult scanWithCalibrationSync({
    required Uint8List imageBytes,
    required GridCalibrationSpec calibration,
    required int totalItems,
  }) {
    return CalibratedGridScannerEngine.scanBytesSync(
      imageBytes: imageBytes,
      calibration: calibration,
      totalItems: totalItems,
    );
  }
}
