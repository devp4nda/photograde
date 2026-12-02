import '../../../core/models/enums.dart';
import '../../scanner/omr/omr_models.dart';

class ScannedPaperDraft {
  const ScannedPaperDraft({
    required this.imagePath,
    required this.scanResult,
    this.scanMode,
  });

  final String imagePath;
  final OmrScanResult scanResult;
  final SheetMode? scanMode;
}

class ScanReviewQueue {
  const ScanReviewQueue({
    required this.examId,
    required this.drafts,
  });

  final String examId;
  final List<ScannedPaperDraft> drafts;
}
