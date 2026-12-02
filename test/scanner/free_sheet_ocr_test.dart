import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:photograde/core/models/enums.dart';
import 'package:photograde/features/scanner/free_sheet/handwritten_ocr_scanner.dart';

void main() {
  group('OcrAnswerPairer', () {
    test('pairs single-line and split-box handwritten A–E answers with confusion guards', () {
      final result = OcrAnswerPairer.parseLines(
        totalItems: 5,
        choiceCount: 5,
        lines: const [
          OcrLineInput(text: '1. A', boundingBox: Rect.fromLTWH(20, 20, 80, 24)),
          OcrLineInput(text: '2)', boundingBox: Rect.fromLTWH(20, 60, 30, 24)),
          OcrLineInput(text: 'E', boundingBox: Rect.fromLTWH(70, 60, 25, 24)),
          OcrLineInput(text: '3. 4', boundingBox: Rect.fromLTWH(20, 100, 80, 24)), // ambiguous A/4
          OcrLineInput(text: '4. 0', boundingBox: Rect.fromLTWH(20, 140, 80, 24)), // ambiguous D/0
          // Q5 intentionally omitted -> blank
        ],
      );

      expect(result.items.length, 5);
      expect(result.items[0].detectedChoice, AnswerChoice.a);
      expect(result.items[0].status, ResponseStatus.detected);

      expect(result.items[1].detectedChoice, AnswerChoice.e);
      expect(result.items[1].status, ResponseStatus.detected);

      expect(result.items[2].detectedChoice, AnswerChoice.a);
      expect(result.items[2].status, ResponseStatus.lowConfidence);

      expect(result.items[3].detectedChoice, AnswerChoice.d);
      expect(result.items[3].status, ResponseStatus.lowConfidence);

      expect(result.items[4].detectedChoice, isNull);
      expect(result.items[4].status, ResponseStatus.blank);
    });

    test('matches "(" confusion pair, prevents cross-column Pass 2 pairing, flags conflicts, and guards 0 dimensions', () {
      final result = OcrAnswerPairer.parseLines(
        totalItems: 4,
        choiceCount: 5,
        imageWidth: 0,
        imageHeight: 0,
        lines: const [
          // "(" confusion guard maps to C with lowConfidence
          OcrLineInput(text: '1. (', boundingBox: Rect.fromLTWH(40, 40, 120, 40)),
          // Left column blank number (2.) must NOT pair with far-right answer ("B")
          OcrLineInput(text: '2.', boundingBox: Rect.fromLTWH(40, 100, 40, 40)),
          OcrLineInput(text: 'B', boundingBox: Rect.fromLTWH(700, 100, 40, 40)),
          // Conflicting duplicate detections downgrade Q3 to lowConfidence
          OcrLineInput(text: '3. A', boundingBox: Rect.fromLTWH(40, 160, 120, 40)),
          OcrLineInput(text: '3. D', boundingBox: Rect.fromLTWH(40, 220, 120, 40)),
        ],
      );

      expect(result.items[0].detectedChoice, AnswerChoice.c);
      expect(result.items[0].status, ResponseStatus.lowConfidence);
      expect(result.items[0].bubbleCenters[AnswerChoice.c]!.x.isFinite, isTrue);

      expect(result.items[1].status, ResponseStatus.blank);

      expect(result.items[2].status, ResponseStatus.lowConfidence);
    });
  });

  group('HandwrittenOcrScanner batch session', () {
    test('reuses injected recognizer across multiple sheets until closed', () async {
      final fakeRecognizer = _FakeOcrTextRecognizer([
        const [
          OcrLineInput(text: '1. A', boundingBox: Rect.fromLTWH(20, 40, 80, 24)),
          OcrLineInput(text: '2. B', boundingBox: Rect.fromLTWH(20, 80, 80, 24)),
        ],
        const [
          OcrLineInput(text: '1. C', boundingBox: Rect.fromLTWH(20, 40, 80, 24)),
          OcrLineInput(text: '2. D', boundingBox: Rect.fromLTWH(20, 80, 80, 24)),
        ],
      ]);

      final session = HandwrittenOcrScanner(recognizer: fakeRecognizer);
      final sheet1 = await session.scanImageFile(
        imagePath: 'sheet_1.jpg',
        totalItems: 2,
      );
      final sheet2 = await session.scanImageFile(
        imagePath: 'sheet_2.jpg',
        totalItems: 2,
      );
      expect(fakeRecognizer.closed, isFalse);

      await session.close();
      expect(fakeRecognizer.closed, isTrue);
      expect(fakeRecognizer.requestedPaths, ['sheet_1.jpg', 'sheet_2.jpg']);
      expect(sheet1.items[0].detectedChoice, AnswerChoice.a);
      expect(sheet1.items[1].detectedChoice, AnswerChoice.b);
      expect(sheet2.items[0].detectedChoice, AnswerChoice.c);
      expect(sheet2.items[1].detectedChoice, AnswerChoice.d);
    });

    test('throws OmrScanException when recognizer returns no text lines', () async {
      final emptyRecognizer = _FakeOcrTextRecognizer([const []]);
      final session = HandwrittenOcrScanner(recognizer: emptyRecognizer);

      await expectLater(
        () => session.scanImageFile(imagePath: 'blank.jpg', totalItems: 5),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('No handwritten answers could be recognized'),
          ),
        ),
      );
      await session.close();
      expect(emptyRecognizer.closed, isTrue);
    });
  });
}

class _FakeOcrTextRecognizer implements OcrTextRecognizer {
  _FakeOcrTextRecognizer(this._responses);

  final List<List<OcrLineInput>> _responses;
  final List<String> requestedPaths = [];
  bool closed = false;

  @override
  Future<List<OcrLineInput>> recognizeFile(String imagePath) async {
    final idx = requestedPaths.length;
    requestedPaths.add(imagePath);
    if (idx < _responses.length) {
      return _responses[idx];
    }
    return const [];
  }

  @override
  Future<void> close() async {
    closed = true;
  }
}
