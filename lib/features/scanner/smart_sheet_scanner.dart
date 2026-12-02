import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../../core/models/entities.dart';
import '../../../core/models/enums.dart';
import 'bordered/bordered_column_scanner.dart';
import 'calibrated/calibrated_grid_scanner.dart';
import 'calibrated/grid_calibration_model.dart';
import 'free_sheet/handwritten_ocr_scanner.dart';
import 'omr/omr_models.dart';
import 'omr/omr_scanner_engine.dart';
import 'shared/luminance_image.dart';

/// Result returned by [SmartSheetScanner] including whether layout auto-fallback triggered.
class SmartScanOutcome {
  const SmartScanOutcome({
    required this.result,
    required this.usedMode,
    this.autoSwitchedFrom,
  });

  final OmrScanResult result;
  final SheetMode usedMode;
  final SheetMode? autoSwitchedFrom;
}

/// Dispatches paper scanning with bidirectional auto-fallback between
/// PhotoGrade Printable OMR and School Bordered-Column bubble sheets, decoding once per sheet.
class SmartSheetScanner {
  /// Synchronous bubble-sheet scanner with bidirectional OMR <-> Bordered fallback
  /// sharing a single decoded [LuminanceImage].
  static SmartScanOutcome scanBubbleSheetSync({
    required Uint8List imageBytes,
    required SheetMode sheetMode,
    required OmrTemplateType omrTemplateType,
    required int totalItems,
    int choiceCount = 5,
    int sheetColumns = 3,
    int rowsPerColumn = 20,
  }) {
    if (sheetMode != SheetMode.omr && sheetMode != SheetMode.borderedColumns) {
      throw OmrScanException(
        'scanBubbleSheetSync does not support ${sheetMode.displayName}.',
      );
    }

    final prep = LuminanceImage.fromEncodedBytes(
      imageBytes,
      tooSmallMessage:
          sheetMode == SheetMode.omr
              ? 'Image resolution is too low to grade accurately. Please retake the photo.'
              : 'Image resolution is too low to grade accurately.',
    );

    OmrScanResult runOmr() => OmrScannerEngine.scanLuminance(
      prep,
      templateType: omrTemplateType,
      totalItems: totalItems,
      choiceCount: choiceCount,
    );

    OmrScanResult runBordered() => BorderedColumnScannerEngine.scanLuminance(
      prep,
      totalItems: totalItems,
      columns: sheetColumns,
      rowsPerColumn: rowsPerColumn,
      choiceCount: choiceCount,
    );

    if (sheetMode == SheetMode.omr) {
      return _runWithFallback(
        primaryMode: SheetMode.omr,
        fallbackMode: SheetMode.borderedColumns,
        runPrimary: runOmr,
        runFallback: runBordered,
      );
    }

    return _runWithFallback(
      primaryMode: SheetMode.borderedColumns,
      fallbackMode: SheetMode.omr,
      runPrimary: runBordered,
      runFallback: runOmr,
    );
  }

  static SmartScanOutcome _runWithFallback({
    required SheetMode primaryMode,
    required SheetMode fallbackMode,
    required OmrScanResult Function() runPrimary,
    required OmrScanResult Function() runFallback,
  }) {
    try {
      final result = runPrimary();
      return SmartScanOutcome(result: result, usedMode: primaryMode);
    } on OmrScanException {
      try {
        final fallback = runFallback();
        return SmartScanOutcome(
          result: fallback,
          usedMode: fallbackMode,
          autoSwitchedFrom: primaryMode,
        );
      } on OmrScanException {
        // Rethrow original error when fallback does not match either.
      }
      rethrow;
    }
  }

  /// Async scanner for an [Exam], running single-decode isolate scans or batch OCR.
  static Future<SmartScanOutcome> scanForExam({
    required Exam exam,
    required int totalItems,
    required Uint8List bytes,
    required String imagePath,
    HandwrittenOcrScanner? ocrSession,
  }) async {
    switch (exam.sheetMode) {
      case SheetMode.omr:
      case SheetMode.borderedColumns:
        final mode = exam.sheetMode;
        final templateType = exam.omrTemplateType;
        final choiceCount = exam.choiceCount;
        final sheetColumns = exam.sheetColumns;
        final rowsPerColumn = exam.rowsPerColumn;
        return Isolate.run(
          () => scanBubbleSheetSync(
            imageBytes: bytes,
            sheetMode: mode,
            omrTemplateType: templateType,
            totalItems: totalItems,
            choiceCount: choiceCount,
            sheetColumns: sheetColumns,
            rowsPerColumn: rowsPerColumn,
          ),
        );
      case SheetMode.calibratedGrid:
        final spec = GridCalibrationSpec.tryParse(exam.calibrationJson);
        if (spec == null) {
          throw const OmrScanException(
            'Grid calibration missing. Please calibrate the sheet layout first.',
          );
        }
        final result = await CalibratedGridScannerEngine.scanBytes(
          imageBytes: bytes,
          calibration: spec,
          totalItems: totalItems,
        );
        return SmartScanOutcome(
          result: result,
          usedMode: SheetMode.calibratedGrid,
        );
      case SheetMode.freeSheetOcr:
        final (:width, :height) = await _readOrientedDimensions(bytes);
        final result = ocrSession != null
            ? await ocrSession.scanImageFile(
                imagePath: imagePath,
                totalItems: totalItems,
                choiceCount: exam.choiceCount,
                imageWidth: width,
                imageHeight: height,
              )
            : await HandwrittenOcrScanner.scanImagePath(
                imagePath: imagePath,
                totalItems: totalItems,
                choiceCount: exam.choiceCount,
                imageWidth: width,
                imageHeight: height,
              );
        return SmartScanOutcome(
          result: result,
          usedMode: SheetMode.freeSheetOcr,
        );
    }
  }

  static Future<({int width, int height})> _readOrientedDimensions(
    Uint8List bytes,
  ) async {
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    try {
      buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final w = descriptor.width;
      final h = descriptor.height;
      if (w > 0 && h > 0) {
        return (width: w, height: h);
      }
    } on Object catch (_) {
      // Fallback to standard portrait bounds if codec metadata cannot be read.
    } finally {
      descriptor?.dispose();
      buffer?.dispose();
    }
    return (width: 1000, height: 1400);
  }
}
