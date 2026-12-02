import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../../core/models/enums.dart';
import '../omr/omr_models.dart';

class OcrLineInput {
  const OcrLineInput({
    required this.text,
    required this.boundingBox,
  });

  final String text;
  final Rect boundingBox;
}

/// Abstract seam over native text recognition for testability and batch reuse.
abstract interface class OcrTextRecognizer {
  Future<List<OcrLineInput>> recognizeFile(String imagePath);
  Future<void> close();
}

class _MlKitOcrTextRecognizer implements OcrTextRecognizer {
  _MlKitOcrTextRecognizer()
    : _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  @override
  Future<List<OcrLineInput>> recognizeFile(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognized = await _recognizer.processImage(inputImage);
    final lines = <OcrLineInput>[];
    for (final block in recognized.blocks) {
      for (final line in block.lines) {
        lines.add(OcrLineInput(text: line.text, boundingBox: line.boundingBox));
      }
    }
    return lines;
  }

  @override
  Future<void> close() => _recognizer.close();
}

/// Pure-Dart parser pairing recognized lines into 1..N multiple-choice answers,
/// applying confusion-pair guards so messy handwriting highlights in amber for review.
class OcrAnswerPairer {
  static final RegExp _linePairRegex = RegExp(
    r'(?:^|\s)(?:Q|No\.?|Item|#)?\s*(\d{1,3})\s*[.):\-]+\s*([A-Za-z0-9(])(?=$|\s|[,;.)])',
    caseSensitive: false,
  );

  static final RegExp _numberOnlyRegex = RegExp(
    r'^(?:Q|No\.?|Item|#)?\s*(\d{1,3})\s*[.):\-]*$',
    caseSensitive: false,
  );

  static final RegExp _choiceOnlyRegex = RegExp(
    r'^([A-Za-z0-9(])$',
    caseSensitive: false,
  );

  static OmrScanResult parseLines({
    required List<OcrLineInput> lines,
    required int totalItems,
    int choiceCount = 5,
    int imageWidth = 1000,
    int imageHeight = 1400,
  }) {
    final safeW = imageWidth > 0 ? imageWidth : 1000;
    final safeH = imageHeight > 0 ? imageHeight : 1400;

    final heights =
        lines
            .map((l) => l.boundingBox.height)
            .where((h) => h > 0 && h.isFinite)
            .toList()
          ..sort();
    final medianH = heights.isEmpty ? 24.0 : heights[heights.length ~/ 2];
    final sameRowTol = (medianH * 0.6).clamp(10.0, 80.0);

    final sorted = [...lines]
      ..sort((a, b) {
        final dy = a.boundingBox.top - b.boundingBox.top;
        if (dy.abs() > sameRowTol) return dy.compareTo(0);
        return a.boundingBox.left.compareTo(b.boundingBox.left);
      });

    final detectedMap = <int, DetectedOmrItem>{};
    final leftoverNumbers = <({int q, Rect box})>[];
    final leftoverLetters = <({String token, Rect box})>[];

    for (final line in sorted) {
      final text = line.text.trim();
      if (text.isEmpty) continue;

      final matches = _linePairRegex.allMatches(text).toList();
      if (matches.isNotEmpty) {
        for (final m in matches) {
          final q = int.tryParse(m.group(1) ?? '');
          final tok = m.group(2) ?? '';
          if (q == null || q < 1 || q > totalItems) continue;
          _putDetected(
            detectedMap,
            _buildItem(
              questionNumber: q,
              rawToken: tok,
              box: line.boundingBox,
              choiceCount: choiceCount,
              imageWidth: safeW,
              imageHeight: safeH,
            ),
          );
        }
        continue;
      }

      final numOnly = _numberOnlyRegex.firstMatch(text);
      if (numOnly != null) {
        final q = int.tryParse(numOnly.group(1) ?? '');
        if (q != null && q >= 1 && q <= totalItems) {
          leftoverNumbers.add((q: q, box: line.boundingBox));
        }
        continue;
      }

      final chOnly = _choiceOnlyRegex.firstMatch(text);
      if (chOnly != null) {
        leftoverLetters.add((token: chOnly.group(1)!, box: line.boundingBox));
      }
    }

    final usedLetters = <int>{};
    for (final numEntry in leftoverNumbers) {
      if (detectedMap.containsKey(numEntry.q)) continue;
      int? bestIdx;
      var bestDist = double.infinity;

      final numH = numEntry.box.height > 0 ? numEntry.box.height : medianH;
      final minDx = -(numH * 0.35);
      final maxDx = math.max(numH * 6.5, safeW * 0.25);

      for (var i = 0; i < leftoverLetters.length; i++) {
        if (usedLetters.contains(i)) continue;
        final l = leftoverLetters[i];
        final dy = (l.box.center.dy - numEntry.box.center.dy).abs();
        final dx = l.box.left - numEntry.box.right;
        if (dy > numH * 1.4 || dx < minDx || dx > maxDx) continue;
        final dist = dx + dy * 2;
        if (dist < bestDist) {
          bestDist = dist;
          bestIdx = i;
        }
      }

      if (bestIdx != null) {
        usedLetters.add(bestIdx);
        final matched = leftoverLetters[bestIdx];
        _putDetected(
          detectedMap,
          _buildItem(
            questionNumber: numEntry.q,
            rawToken: matched.token,
            box: matched.box,
            choiceCount: choiceCount,
            imageWidth: safeW,
            imageHeight: safeH,
          ),
        );
      }
    }

    final items = <DetectedOmrItem>[];
    for (var q = 1; q <= totalItems; q++) {
      items.add(
        detectedMap[q] ??
            DetectedOmrItem(
              questionNumber: q,
              detectedChoice: null,
              status: ResponseStatus.blank,
              confidence: 0.5,
              fillScores: const {},
              bubbleCenters: const {},
            ),
      );
    }

    return OmrScanResult(
      templateType: OmrTemplateType.bestFitForCount(totalItems),
      items: items,
      fiducialCornersNormalized: const [
        Point2D(0.05, 0.05),
        Point2D(0.95, 0.05),
        Point2D(0.95, 0.95),
        Point2D(0.05, 0.95),
      ],
      imageWidth: safeW,
      imageHeight: safeH,
    );
  }

  static void _putDetected(
    Map<int, DetectedOmrItem> detectedMap,
    DetectedOmrItem item,
  ) {
    final existing = detectedMap[item.questionNumber];
    if (existing == null) {
      detectedMap[item.questionNumber] = item;
      return;
    }
    if (existing.detectedChoice != item.detectedChoice) {
      final preferred = item.confidence >= existing.confidence ? item : existing;
      detectedMap[item.questionNumber] = DetectedOmrItem(
        questionNumber: item.questionNumber,
        detectedChoice: preferred.detectedChoice,
        status: ResponseStatus.lowConfidence,
        confidence: 0.40,
        fillScores: preferred.fillScores,
        bubbleCenters: preferred.bubbleCenters,
      );
    } else if (item.confidence > existing.confidence) {
      detectedMap[item.questionNumber] = item;
    }
  }

  static DetectedOmrItem _buildItem({
    required int questionNumber,
    required String rawToken,
    required Rect box,
    required int choiceCount,
    required int imageWidth,
    required int imageHeight,
  }) {
    final direct = AnswerChoice.tryParse(rawToken, maxChoices: choiceCount);
    final pt = Point2D(
      (box.center.dx / imageWidth).clamp(0.0, 1.0),
      (box.center.dy / imageHeight).clamp(0.0, 1.0),
    );

    if (direct != null) {
      return DetectedOmrItem(
        questionNumber: questionNumber,
        detectedChoice: direct,
        status: ResponseStatus.detected,
        confidence: 0.88,
        fillScores: {direct: 1.0},
        bubbleCenters: {direct: pt},
      );
    }

    final mapped = switch (rawToken.toUpperCase()) {
      '4' => AnswerChoice.a,
      '8' => AnswerChoice.b,
      'G' || '(' => AnswerChoice.c,
      '0' || 'O' => AnswerChoice.d,
      'F' || '3' => choiceCount >= 5 ? AnswerChoice.e : null,
      _ => null,
    };

    return DetectedOmrItem(
      questionNumber: questionNumber,
      detectedChoice: mapped,
      status: ResponseStatus.lowConfidence,
      confidence: 0.45,
      fillScores: mapped != null ? {mapped: 0.6} : const {},
      bubbleCenters: mapped != null ? {mapped: pt} : const {},
    );
  }
}

/// Reusable disposable batch OCR session for free-sheet handwritten answers.
class HandwrittenOcrScanner {
  HandwrittenOcrScanner({OcrTextRecognizer? recognizer})
    : _recognizer = recognizer ?? _MlKitOcrTextRecognizer();

  final OcrTextRecognizer _recognizer;

  Future<OmrScanResult> scanImageFile({
    required String imagePath,
    required int totalItems,
    int choiceCount = 5,
    int imageWidth = 1000,
    int imageHeight = 1400,
  }) async {
    final lines = await _recognizer.recognizeFile(imagePath);
    if (lines.isEmpty) {
      throw const OmrScanException(
        'No handwritten answers could be recognized. Ensure clear lighting and distinct numbering (e.g. "1. A").',
      );
    }
    return OcrAnswerPairer.parseLines(
      lines: lines,
      totalItems: totalItems,
      choiceCount: choiceCount,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
    );
  }

  Future<void> close() => _recognizer.close();

  static Future<OmrScanResult> scanImagePath({
    required String imagePath,
    required int totalItems,
    int choiceCount = 5,
    int imageWidth = 1000,
    int imageHeight = 1400,
  }) async {
    final session = HandwrittenOcrScanner();
    try {
      return await session.scanImageFile(
        imagePath: imagePath,
        totalItems: totalItems,
        choiceCount: choiceCount,
        imageWidth: imageWidth,
        imageHeight: imageHeight,
      );
    } finally {
      await session.close();
    }
  }
}
