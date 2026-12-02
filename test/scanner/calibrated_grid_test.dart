import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:photograde/core/models/enums.dart';
import 'package:photograde/features/scanner/bordered/bordered_column_scanner.dart';
import 'package:photograde/features/scanner/calibrated/grid_calibration_model.dart';
import 'package:photograde/features/scanner/omr/omr_models.dart';

void main() {
  test('GridCalibrationSpec JSON round-trip and CalibratedGrid scan', () {
    const spec = GridCalibrationSpec(
      rowsPerColumn: 10,
      choiceCount: 5,
      columns: [
        CalibratedColumnQuad(
          corners: [
            Point2D(0.10, 0.10),
            Point2D(0.50, 0.10),
            Point2D(0.50, 0.90),
            Point2D(0.10, 0.90),
          ],
        ),
      ],
    );

    final parsed = GridCalibrationSpec.tryParse(spec.toJsonString());
    expect(parsed, isNotNull);
    expect(parsed!.rowsPerColumn, 10);
    expect(parsed.choiceCount, 5);
    expect(parsed.columns.single.corners.length, 4);

    // Build borderless white sheet and fill Q1=E, Q2=C inside calibrated quad.
    const w = 600;
    const h = 800;
    final canvas = img.Image(width: w, height: h);
    img.fill(canvas, color: img.ColorRgba8(246, 246, 246, 255));

    final du = 0.625 / 4;
    final dv = 0.910 / 9;

    void shade(int row, int choiceIdx) {
      final u = 0.275 + choiceIdx * du;
      final v = 0.045 + row * dv;
      final cx = ((0.10 + u * 0.40) * w).round();
      final cy = ((0.10 + v * 0.80) * h).round();
      img.fillCircle(
        canvas,
        x: cx,
        y: cy,
        radius: 10,
        color: img.ColorRgba8(25, 25, 25, 255),
      );
    }

    shade(0, 4); // Q1 = E
    shade(1, 2); // Q2 = C

    final png = Uint8List.fromList(img.encodePng(canvas));
    final result = BorderedColumnScannerEngine.scanWithCalibrationSync(
      imageBytes: png,
      calibration: parsed,
      totalItems: 10,
    );

    expect(result.items[0].detectedChoice, AnswerChoice.e);
    expect(result.items[1].detectedChoice, AnswerChoice.c);
    expect(result.items[2].status, ResponseStatus.blank);

    // Rejects malformed, <4 corner, out-of-range, and invalid metadata specs.
    expect(GridCalibrationSpec.tryParse('not json'), isNull);
    expect(
      GridCalibrationSpec.tryParse('{"rowsPerColumn":0,"choiceCount":5,"columns":[]}'),
      isNull,
    );
    expect(
      GridCalibrationSpec.tryParse(
        '{"rowsPerColumn":10,"choiceCount":3,"columns":[{"corners":[{"x":0,"y":0},{"x":1,"y":0},{"x":1,"y":1},{"x":0,"y":1}]}]}',
      ),
      isNull,
    );
    expect(
      GridCalibrationSpec.tryParse(
        '{"rowsPerColumn":10,"choiceCount":5,"columns":[{"corners":[{"x":0,"y":0},{"x":1.5,"y":0},{"x":1,"y":1},{"x":0,"y":1}]}]}',
      ),
      isNull,
    );
    expect(
      GridCalibrationSpec.tryParse(
        '{"rowsPerColumn":10,"choiceCount":5,"columns":[{"corners":[{"x":0,"y":0},{"x":1,"y":0},{"x":1,"y":1}]}]}',
      ),
      isNull,
    );
  });
}
