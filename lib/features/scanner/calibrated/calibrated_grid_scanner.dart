import 'dart:isolate';
import 'dart:typed_data';

import '../models/scan_models.dart';
import '../shared/luminance_image.dart';
import '../shared/quad_bubble_grid_scorer.dart';
import 'grid_calibration_model.dart';

/// Grades custom borderless bubble sheets from saved normalized column quads.
class CalibratedGridScannerEngine {
  static Future<OmrScanResult> scanBytes({
    required Uint8List imageBytes,
    required GridCalibrationSpec calibration,
    required int totalItems,
  }) {
    return Isolate.run(
      () => scanBytesSync(
        imageBytes: imageBytes,
        calibration: calibration,
        totalItems: totalItems,
      ),
    );
  }

  static OmrScanResult scanBytesSync({
    required Uint8List imageBytes,
    required GridCalibrationSpec calibration,
    required int totalItems,
  }) {
    final prep = LuminanceImage.fromEncodedBytes(imageBytes);
    final quadsPx = calibration.columns
        .map(
          (col) => col.corners
              .map((pt) => Point2D(pt.x * prep.width, pt.y * prep.height))
              .toList(),
        )
        .toList();

    return QuadBubbleGridScorer.scanColumnQuads(
      image: prep,
      columnQuadsPx: quadsPx,
      totalItems: totalItems,
      rowsPerColumn: calibration.rowsPerColumn,
      choiceCount: calibration.choiceCount,
      autoRefineGrid: false,
    );
  }
}
