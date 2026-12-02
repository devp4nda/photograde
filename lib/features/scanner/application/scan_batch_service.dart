import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/entities.dart';
import '../../../core/models/enums.dart';
import '../../grading/domain/scan_review_queue.dart';
import '../calibrated/grid_calibration_model.dart';
import '../free_sheet/handwritten_ocr_scanner.dart';
import '../omr/omr_models.dart';
import '../smart_sheet_scanner.dart';

const _uuid = Uuid();

/// Outcome from scanning a batch of captured or gallery photos.
class ScanBatchResult {
  const ScanBatchResult({
    required this.queue,
    required this.autoSwitchedMode,
    required this.failures,
  });

  final ScanReviewQueue queue;
  final SheetMode? autoSwitchedMode;
  final List<String> failures;
}

/// Persists scan JPEGs locally, runs offline calibration if needed, and grades a batch.
abstract final class ScanBatchService {
  static Future<ScanBatchResult?> processBatch({
    required Exam exam,
    required List<AnswerKeyItem> answerKey,
    required List<({Uint8List bytes, String sourceName})> files,
    required Future<Exam?> Function(Exam exam, String sampleImagePath)
    onCalibrateNeeded,
  }) async {
    if (files.isEmpty) return null;

    final docsDir = await getApplicationDocumentsDirectory();
    final scansDir = Directory(p.join(docsDir.path, 'scans', exam.id));
    if (!await scansDir.exists()) {
      await scansDir.create(recursive: true);
    }

    var activeExam = exam;
    if (activeExam.sheetMode == SheetMode.calibratedGrid &&
        GridCalibrationSpec.tryParse(activeExam.calibrationJson) == null) {
      final samplePath = p.join(scansDir.path, 'sample_${_uuid.v4()}.jpg');
      await File(samplePath).writeAsBytes(files.first.bytes, flush: true);
      Exam? calibrated;
      try {
        calibrated = await onCalibrateNeeded(activeExam, samplePath);
      } finally {
        try {
          final sampleFile = File(samplePath);
          if (await sampleFile.exists()) {
            await sampleFile.delete();
          }
        } on Object catch (_) {}
      }
      if (calibrated == null) return null;
      activeExam = calibrated;
    }

    final ocrSession = activeExam.sheetMode == SheetMode.freeSheetOcr
        ? HandwrittenOcrScanner()
        : null;

    final scannedDrafts = <ScannedPaperDraft>[];
    final failures = <String>[];
    SheetMode? autoSwitchedMode;

    try {
      for (final file in files) {
        final savedPath = p.join(scansDir.path, '${_uuid.v4()}.jpg');
        await File(savedPath).writeAsBytes(file.bytes, flush: true);

        try {
          final outcome = await SmartSheetScanner.scanForExam(
            exam: activeExam,
            totalItems: answerKey.length,
            bytes: file.bytes,
            imagePath: savedPath,
            ocrSession: ocrSession,
          );
          if (outcome.autoSwitchedFrom != null) {
            autoSwitchedMode = outcome.usedMode;
          }
          scannedDrafts.add(
            ScannedPaperDraft(
              imagePath: savedPath,
              scanResult: outcome.result,
              scanMode: outcome.usedMode,
            ),
          );
        } on OmrScanException catch (e) {
          try {
            final failedFile = File(savedPath);
            if (await failedFile.exists()) {
              await failedFile.delete();
            }
          } on Object catch (_) {}
          failures.add('${file.sourceName}: ${e.message}');
        }
      }
    } finally {
      await ocrSession?.close();
    }

    if (scannedDrafts.isEmpty) {
      throw OmrScanException(
        failures.isNotEmpty
            ? failures.first
            : 'Could not read any answer sheets.',
      );
    }

    return ScanBatchResult(
      queue: ScanReviewQueue(examId: activeExam.id, drafts: scannedDrafts),
      autoSwitchedMode: autoSwitchedMode,
      failures: failures,
    );
  }
}
