import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:photograde/core/models/enums.dart';
import 'package:photograde/features/scanner/bordered/bordered_column_scanner.dart';
import 'package:photograde/features/scanner/bordered/live_frame_analyzer.dart';

void main() {
  group('BorderedColumnScannerEngine on 4 real student papers', () {
    test('grades Paper 4 (50 items A–E) with exact match including blank Q34', () {
      final bytes = File('test/fixtures/real_sheets/paper4.jpg').readAsBytesSync();
      final result = BorderedColumnScannerEngine.scanBytesSync(
        imageBytes: bytes,
        totalItems: 50,
        columns: 3,
        rowsPerColumn: 20,
        choiceCount: 5,
      );

      expect(result.items.length, 50);

      const expected = <int, AnswerChoice?>{
        1: AnswerChoice.a,
        2: AnswerChoice.a,
        3: AnswerChoice.b,
        4: AnswerChoice.a,
        5: AnswerChoice.b,
        6: AnswerChoice.a,
        7: AnswerChoice.b,
        8: AnswerChoice.a,
        9: AnswerChoice.c,
        10: AnswerChoice.a,
        11: AnswerChoice.b,
        12: AnswerChoice.a,
        13: AnswerChoice.a,
        14: AnswerChoice.a,
        15: AnswerChoice.a,
        16: AnswerChoice.b,
        17: AnswerChoice.b,
        18: AnswerChoice.b,
        19: AnswerChoice.b,
        20: AnswerChoice.c,
        21: AnswerChoice.b,
        22: AnswerChoice.b,
        23: AnswerChoice.a,
        24: AnswerChoice.c,
        25: AnswerChoice.d,
        26: AnswerChoice.c,
        27: AnswerChoice.c,
        28: AnswerChoice.d,
        29: AnswerChoice.a,
        30: AnswerChoice.b,
        31: AnswerChoice.d,
        32: AnswerChoice.d,
        33: AnswerChoice.c,
        34: null, // blank
        35: AnswerChoice.b,
        36: AnswerChoice.b,
        37: AnswerChoice.b,
        38: AnswerChoice.c,
        39: AnswerChoice.c,
        40: AnswerChoice.d,
        41: AnswerChoice.c,
        42: AnswerChoice.a,
        43: AnswerChoice.a,
        44: AnswerChoice.d,
        45: AnswerChoice.a,
        46: AnswerChoice.a,
        47: AnswerChoice.b,
        48: AnswerChoice.b,
        49: AnswerChoice.a,
        50: AnswerChoice.a,
      };

      for (final entry in expected.entries) {
        final item = result.items[entry.key - 1];
        expect(
          item.detectedChoice,
          entry.value,
          reason:
              'Paper 4 Q${entry.key}: expected ${entry.value?.label}, got ${item.detectedChoice?.label} '
              '(status=${item.status}, fills=${item.fillScores})',
        );
      }
      expect(result.items[33].status, ResponseStatus.blank);
    });

    test('detects all 3 columns and flags erasures/cross-outs on Papers 1, 2, 3', () {
      // Paper 1 (clipped 4th box on right must be ignored; Q8, Q9, Q34, Q43 have cross-outs)
      final p1 = BorderedColumnScannerEngine.scanBytesSync(
        imageBytes: File('test/fixtures/real_sheets/paper1.jpg').readAsBytesSync(),
        totalItems: 50,
      );
      expect(p1.items.length, 50);
      for (final q in [8, 9, 34, 43]) {
        expect(
          p1.items[q - 1].hasErasure,
          isTrue,
          reason:
              'Paper 1 Q$q has visible cross-out; status=${p1.items[q - 1].status}, '
              'fills=${p1.items[q - 1].fillScores}, cross=${p1.items[q - 1].crossOutScores}',
        );
      }
      expect(p1.items[0].detectedChoice, AnswerChoice.b);
      expect(p1.items[19].detectedChoice, AnswerChoice.c);
      expect(p1.items[49].detectedChoice, AnswerChoice.c);

      // Paper 2 (Q3 double/crossed-out, Q34 single X'd bubble)
      final p2 = BorderedColumnScannerEngine.scanBytesSync(
        imageBytes: File('test/fixtures/real_sheets/paper2.jpg').readAsBytesSync(),
        totalItems: 50,
      );
      expect(p2.items.length, 50);
      for (final q in [3, 34]) {
        expect(
          p2.items[q - 1].hasErasure,
          isTrue,
          reason:
              'Paper 2 Q$q has visible cross-out; status=${p2.items[q - 1].status}, '
              'fills=${p2.items[q - 1].fillScores}, cross=${p2.items[q - 1].crossOutScores}',
        );
      }
      expect(p2.items[0].detectedChoice, AnswerChoice.a);
      expect(p2.items[49].detectedChoice, AnswerChoice.b);

      // Paper 3 (Q34 single X'd bubble)
      final p3 = BorderedColumnScannerEngine.scanBytesSync(
        imageBytes: File('test/fixtures/real_sheets/paper3.jpg').readAsBytesSync(),
        totalItems: 50,
      );
      expect(p3.items.length, 50);
      expect(
        p3.items[33].hasErasure,
        isTrue,
        reason:
            'Paper 3 Q34 has visible X mark; status=${p3.items[33].status}, '
            'fills=${p3.items[33].fillScores}, cross=${p3.items[33].crossOutScores}',
      );
      expect(p3.items[0].detectedChoice, AnswerChoice.b);
      expect(p3.items[49].detectedChoice, AnswerChoice.a);
    });

    test('remains accurate under +-4 deg handheld tilt', () {
      final orig = img.decodeImage(
        File('test/fixtures/real_sheets/paper1.jpg').readAsBytesSync(),
      )!;

      for (final angle in [4, -4]) {
        final rot = img.copyRotate(orig, angle: angle);
        final res = BorderedColumnScannerEngine.scanBytesSync(
          imageBytes: Uint8List.fromList(img.encodeJpg(rot, quality: 92)),
          totalItems: 50,
        );
        expect(res.items.length, 50);
        expect(res.items[0].detectedChoice, AnswerChoice.b, reason: 'tilt $angle Q1');
        expect(res.items[3].detectedChoice, AnswerChoice.a, reason: 'tilt $angle Q4');
        expect(res.items[19].detectedChoice, AnswerChoice.c, reason: 'tilt $angle Q20');
        expect(res.items[49].detectedChoice, AnswerChoice.c, reason: 'tilt $angle Q50');
        for (final q in [8, 9, 34, 43]) {
          expect(res.items[q - 1].hasErasure, isTrue, reason: 'tilt $angle Q$q');
        }
        expect(
          res.items.where((i) => i.status == ResponseStatus.blank).length,
          0,
          reason: 'tilt $angle should have 0 false blanks',
        );
      }
    });

    test('remains accurate under 35% directional side shadow', () {
      final orig = img.decodeImage(
        File('test/fixtures/real_sheets/paper1.jpg').readAsBytesSync(),
      )!;

      final shadowed = orig.clone();
      for (var y = 0; y < shadowed.height; y++) {
        for (var x = 0; x < shadowed.width; x++) {
          final px = shadowed.getPixel(x, y);
          final f = 1.0 - 0.35 * (x / shadowed.width);
          shadowed.setPixelRgba(
            x,
            y,
            (px.r * f).round().clamp(0, 255),
            (px.g * f).round().clamp(0, 255),
            (px.b * f).round().clamp(0, 255),
            255,
          );
        }
      }
      final shadowRes = BorderedColumnScannerEngine.scanBytesSync(
        imageBytes: Uint8List.fromList(img.encodeJpg(shadowed, quality: 92)),
        totalItems: 50,
      );
      expect(shadowRes.items[0].detectedChoice, AnswerChoice.b);
      expect(shadowRes.items[3].detectedChoice, AnswerChoice.a);
      expect(
        shadowRes.items.where((i) => i.status == ResponseStatus.blank).length,
        0,
      );
    });

    test('remains accurate under lighter pencil contrast', () {
      final orig = img.decodeImage(
        File('test/fixtures/real_sheets/paper1.jpg').readAsBytesSync(),
      )!;

      final light = orig.clone();
      for (var y = 0; y < light.height; y++) {
        for (var x = 0; x < light.width; x++) {
          final px = light.getPixel(x, y);
          light.setPixelRgba(
            x,
            y,
            (px.r * 0.65 + 85).round().clamp(0, 255),
            (px.g * 0.65 + 85).round().clamp(0, 255),
            (px.b * 0.65 + 85).round().clamp(0, 255),
            255,
          );
        }
      }
      final lightRes = BorderedColumnScannerEngine.scanBytesSync(
        imageBytes: Uint8List.fromList(img.encodeJpg(light, quality: 92)),
        totalItems: 50,
      );
      expect(lightRes.items[0].detectedChoice, AnswerChoice.b);
      expect(lightRes.items[3].detectedChoice, AnswerChoice.a);
      expect(
        lightRes.items.where((i) => i.status == ResponseStatus.blank).length,
        0,
      );
    });

    test('auto-orients 90 deg sideways sheet accurately', () {
      final orig = img.decodeImage(
        File('test/fixtures/real_sheets/paper1.jpg').readAsBytesSync(),
      )!;

      final sideways = img.copyRotate(orig, angle: 90);
      final sideRes = BorderedColumnScannerEngine.scanBytesSync(
        imageBytes: Uint8List.fromList(img.encodeJpg(sideways, quality: 92)),
        totalItems: 50,
      );
      expect(sideRes.items[0].detectedChoice, AnswerChoice.b);
      expect(sideRes.items[49].detectedChoice, AnswerChoice.c);
      expect(
        sideRes.items.where((i) => i.status == ResponseStatus.blank).length,
        0,
      );
    });

    test(
      'auto-orients sideways 5-column (100-item) University of Mindanao blank sheet with 0 false marks',
      () {
        final bytes = File(
          'test/fixtures/real_sheets/blank_um_5col.jpg',
        ).readAsBytesSync();
        final res = BorderedColumnScannerEngine.scanBytesSync(
          imageBytes: bytes,
          totalItems: 100,
          columns: 5,
          rowsPerColumn: 20,
          choiceCount: 5,
        );
        expect(res.items.length, 100);
        final nonBlank = res.items
            .where((i) => i.status != ResponseStatus.blank)
            .toList();
        expect(nonBlank, isEmpty, reason: 'Blank UM sheet must report 100 blanks');
      },
    );

    test(
      'auto-orients 180 deg upside-down paper4 and preserves all 50 items including blank Q34',
      () {
        final uprightBytes = File(
          'test/fixtures/real_sheets/paper4.jpg',
        ).readAsBytesSync();
        final uprightRes = BorderedColumnScannerEngine.scanBytesSync(
          imageBytes: uprightBytes,
          totalItems: 50,
        );
        final flipped = img.copyRotate(
          img.decodeImage(uprightBytes)!,
          angle: 180,
        );
        final flippedRes = BorderedColumnScannerEngine.scanBytesSync(
          imageBytes: Uint8List.fromList(img.encodeJpg(flipped, quality: 92)),
          totalItems: 50,
        );

        expect(flippedRes.items.length, 50);
        expect(flippedRes.items[33].status, ResponseStatus.blank);
        for (var i = 0; i < 50; i++) {
          expect(
            flippedRes.items[i].detectedChoice,
            uprightRes.items[i].detectedChoice,
            reason: '180 deg rotated paper4 mismatch at Q${i + 1}',
          );
          expect(
            flippedRes.items[i].status,
            uprightRes.items[i].status,
            reason: '180 deg rotated paper4 status mismatch at Q${i + 1}',
          );
        }
      },
    );

    test(
      'scans visible 2 columns (40 items) of folded UM sheet with 0 false marks and rejects 5-column request',
      () {
        final bytes = File(
          'test/fixtures/real_sheets/blank_um_folded.jpg',
        ).readAsBytesSync();
        final partialRes = BorderedColumnScannerEngine.scanBytesSync(
          imageBytes: bytes,
          totalItems: 40,
          columns: 2,
          rowsPerColumn: 20,
          choiceCount: 5,
        );
        expect(partialRes.items.length, 40);
        expect(
          partialRes.items.where((i) => i.status != ResponseStatus.blank),
          isEmpty,
          reason: 'Visible 2 columns of folded UM sheet should report 40 blanks',
        );

        expect(
          () => BorderedColumnScannerEngine.scanBytesSync(
            imageBytes: bytes,
            totalItems: 100,
            columns: 5,
            rowsPerColumn: 20,
            choiceCount: 5,
          ),
          throwsA(
            isA<Exception>().having(
              (e) => e.runtimeType.toString(),
              'exception type',
              'OmrScanException',
            ),
          ),
        );
      },
    );

    test('LiveFrameAnalyzer locks onto all 3 bordered columns on real paper4', () {
      // Simulate an Android landscape Y-plane stream rotated 90° CW by sensorOrientation=90.
      final decoded = img.decodeImage(
        File('test/fixtures/real_sheets/paper4.jpg').readAsBytesSync(),
      )!;
      final sensorRaw = img.copyRotate(decoded, angle: -90);
      final yBytes = Uint8List(sensorRaw.width * sensorRaw.height);
      for (var y = 0; y < sensorRaw.height; y++) {
        for (var x = 0; x < sensorRaw.width; x++) {
          final px = sensorRaw.getPixel(x, y);
          yBytes[y * sensorRaw.width + x] =
              (0.299 * px.r + 0.587 * px.g + 0.114 * px.b).round().clamp(0, 255);
        }
      }

      final analysis = LiveFrameAnalyzer.analyzeYPlaneSync(
        yBytes: yBytes,
        srcWidth: sensorRaw.width,
        srcHeight: sensorRaw.height,
        bytesPerRow: sensorRaw.width,
        sensorOrientation: 90,
        expectedColumns: 3,
      );

      expect(analysis.detectedColumns, 3);
      expect(analysis.boxPolygonsNormalized.length, 3);
      expect(analysis.isFlat, isTrue);
      expect(analysis.isSharp, isTrue);
      expect(analysis.isEvenlyLit, isTrue);
    });
  });
}
