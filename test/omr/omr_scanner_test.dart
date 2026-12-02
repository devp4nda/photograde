import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:photograde/core/models/enums.dart';
import 'package:photograde/features/omr_templates/omr_template_spec.dart';
import 'package:photograde/features/scanner/omr/homography.dart';
import 'package:photograde/features/scanner/omr/omr_models.dart';
import 'package:photograde/features/scanner/omr/omr_scanner_engine.dart';
import 'package:photograde/features/scanner/smart_sheet_scanner.dart';

Uint8List _renderSyntheticSheet({
  required OmrTemplateType type,
  required int itemCount,
  required Map<int, List<AnswerChoice>> shaded,
  Map<int, AnswerChoice> faintMarks = const {},
  double tiltDx = 0,
  double shadowStrength = 0,
}) {
  const width = 900;
  const height = 1100;
  final canvas = img.Image(width: width, height: height);

  // Paper background with optional diagonal shadow lighting
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final shadow = shadowStrength * ((x / width + y / height) / 2.0);
      final lum = (248 - shadow * 65).round().clamp(140, 255);
      canvas.setPixelRgba(x, y, lum, lum, lum, 255);
    }
  }

  final dstCorners = [
    Point2D(90 + tiltDx, 110),
    Point2D(810 - tiltDx * 0.5, 125),
    Point2D(825, 985),
    Point2D(75, 970),
  ];
  final h = ProjectiveHomography.fromUnitSquare(dstCorners);

  // Draw 4 solid black square fiducial markers
  const fidHalf = 14;
  for (final c in dstCorners) {
    img.fillRect(
      canvas,
      x1: (c.x - fidHalf).round(),
      y1: (c.y - fidHalf).round(),
      x2: (c.x + fidHalf).round(),
      y2: (c.y + fidHalf).round(),
      color: img.ColorRgba8(15, 15, 15, 255),
    );
  }

  final spec = OmrTemplateSpec.forType(type);
  final bubbles = spec.bubblesForItemCount(itemCount);

  for (final b in bubbles) {
    final center = h.transform(b.u, b.v);
    final edge = h.transform(b.u + b.radiusU, b.v);
    final rPx = center.distanceTo(edge).round();

    img.drawCircle(
      canvas,
      x: center.x.round(),
      y: center.y.round(),
      radius: rPx,
      color: img.ColorRgba8(70, 70, 70, 255),
    );

    final choices = shaded[b.questionNumber] ?? const [];
    if (choices.contains(b.choice)) {
      img.fillCircle(
        canvas,
        x: center.x.round(),
        y: center.y.round(),
        radius: math.max(3, (rPx * 0.85).round()),
        color: img.ColorRgba8(28, 28, 28, 255),
      );
    } else if (faintMarks[b.questionNumber] == b.choice) {
      img.fillCircle(
        canvas,
        x: center.x.round(),
        y: center.y.round(),
        radius: math.max(3, (rPx * 0.72).round()),
        color: img.ColorRgba8(165, 165, 165, 255),
      );
    }
  }

  return Uint8List.fromList(img.encodePng(canvas));
}

void main() {
  group('OmrScannerEngine', () {
    test(
      'accurately grades 20-item sheet with tilt, shadow, blank, and double mark',
      () {
        final shaded = <int, List<AnswerChoice>>{
          for (var q = 1; q <= 20; q++)
            if (q != 5 && q != 12 && q != 18)
              q: [AnswerChoice.values[(q - 1) % 4]],
          12: [AnswerChoice.a, AnswerChoice.c], // double-shaded
        };
        final faint = <int, AnswerChoice>{18: AnswerChoice.b};

        final png = _renderSyntheticSheet(
          type: OmrTemplateType.items20,
          itemCount: 20,
          shaded: shaded,
          faintMarks: faint,
          tiltDx: 28,
          shadowStrength: 0.75,
        );

        final result = OmrScannerEngine.scanBytesSync(
          imageBytes: png,
          templateType: OmrTemplateType.items20,
          totalItems: 20,
        );

        expect(result.items.length, 20);

        for (var q = 1; q <= 20; q++) {
          final item = result.items[q - 1];
          if (q == 5) {
            expect(item.status, ResponseStatus.blank, reason: 'Q5 is blank');
            expect(item.detectedChoice, isNull);
          } else if (q == 12) {
            expect(
              item.status,
              ResponseStatus.multiple,
              reason: 'Q12 has 2 shaded bubbles',
            );
          } else if (q == 18) {
            expect(
              item.status,
              ResponseStatus.lowConfidence,
              reason: 'Q18 has faint pencil mark',
            );
            expect(item.detectedChoice, AnswerChoice.b);
          } else {
            expect(item.status, ResponseStatus.detected, reason: 'Q$q');
            expect(
              item.detectedChoice,
              AnswerChoice.values[(q - 1) % 4],
              reason: 'Q$q',
            );
          }
        }
      },
    );

    test('accurately grades 50-item 2-column OMR sheet', () {
      final shaded = <int, List<AnswerChoice>>{
        for (var q = 1; q <= 50; q++) q: [AnswerChoice.values[(q * 3) % 4]],
      };

      final png = _renderSyntheticSheet(
        type: OmrTemplateType.items50,
        itemCount: 50,
        shaded: shaded,
      );

      final result = OmrScannerEngine.scanBytesSync(
        imageBytes: png,
        templateType: OmrTemplateType.items50,
        totalItems: 50,
      );

      expect(result.items.length, 50);
      for (var q = 1; q <= 50; q++) {
        expect(result.items[q - 1].status, ResponseStatus.detected);
        expect(
          result.items[q - 1].detectedChoice,
          AnswerChoice.values[(q * 3) % 4],
        );
      }
    });

    test('throws actionable OmrScanException when corner markers are missing', () {
      final blank = img.Image(width: 600, height: 800);
      img.fill(blank, color: img.ColorRgba8(245, 245, 245, 255));
      final bytes = Uint8List.fromList(img.encodePng(blank));

      expect(
        () => OmrScannerEngine.scanBytesSync(
          imageBytes: bytes,
          templateType: OmrTemplateType.items20,
          totalItems: 20,
        ),
        throwsA(isA<OmrScanException>()),
      );
    });

    test(
      'rejects bordered school sheets (no false fiducials on oval bubbles)',
      () {
        for (var i = 1; i <= 4; i++) {
          final file = File('test/fixtures/real_sheets/paper$i.jpg');
          final bytes = file.readAsBytesSync();
          expect(
            () => OmrScannerEngine.scanBytesSync(
              imageBytes: bytes,
              templateType: OmrTemplateType.items50,
              totalItems: 50,
              choiceCount: 5,
            ),
            throwsA(isA<OmrScanException>()),
            reason: 'paper$i.jpg must not match OMR square fiducials',
          );
        }
      },
    );

    test(
      'SmartSheetScanner auto-falls back from OMR to Bordered Sheet on real 3x20 paper',
      () {
        final bytes = File(
          'test/fixtures/real_sheets/paper4.jpg',
        ).readAsBytesSync();

        final outcome = SmartSheetScanner.scanBubbleSheetSync(
          imageBytes: bytes,
          sheetMode: SheetMode.omr,
          omrTemplateType: OmrTemplateType.items50,
          totalItems: 50,
          choiceCount: 5,
          sheetColumns: 3,
          rowsPerColumn: 20,
        );

        expect(outcome.usedMode, SheetMode.borderedColumns);
        expect(outcome.autoSwitchedFrom, SheetMode.omr);
        expect(outcome.result.items.length, 50);
        expect(outcome.result.items[33].status, ResponseStatus.blank);
        expect(
          outcome.result.items
              .where((i) => i.status == ResponseStatus.detected)
              .length,
          49,
        );
      },
    );
  });
}
