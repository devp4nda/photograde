import 'package:flutter_test/flutter_test.dart';
import 'package:photograde/core/models/enums.dart';
import 'package:photograde/features/exams/presentation/exam_form_validator.dart';

void main() {
  group('ExamFormValidator.validate', () {
    test('accepts valid configurations across all 4 sheet modes and 3 erasure policies', () {
      for (final mode in SheetMode.values) {
        for (final policy in ErasurePolicyMode.values) {
          final res = ExamFormValidator.validate(
            title: 'Midterm Exam',
            itemsText: '50',
            pointsText: '1.5',
            passingText: '75',
            sheetMode: mode,
            colsText: '3',
            rowsPerColText: '20',
            erasurePolicy: policy,
            erasureLimitText: '3',
          );
          expect(res.isValid, isTrue, reason: '$mode / $policy should pass');
          expect(res.parsedItems, 50);
          expect(res.parsedPoints, 1.5);
          expect(res.parsedPassing, 75.0);
          expect(res.parsedCols, 3);
          expect(res.parsedRows, 20);
          if (policy == ErasurePolicyMode.limited) {
            expect(res.parsedErasureLimit, 3);
          }
        }
      }
    });

    test('validates title, items, points, and passing boundaries', () {
      final invalidLow = ExamFormValidator.validate(
        title: '   ',
        itemsText: '0',
        pointsText: '0',
        passingText: '-1',
        sheetMode: SheetMode.borderedColumns,
        colsText: '0',
        rowsPerColText: '4',
        erasurePolicy: ErasurePolicyMode.limited,
        erasureLimitText: '0',
      );
      expect(invalidLow.isValid, isFalse);
      expect(invalidLow.titleError, 'Exam title is required');
      expect(invalidLow.itemsError, '1 to 100');
      expect(invalidLow.pointsError, 'Must be > 0');
      expect(invalidLow.passingError, '0 to 100');
      expect(invalidLow.colsError, '1 to 6');
      expect(invalidLow.rowsError, '5 to 50');
      expect(invalidLow.erasureError, 'Enter 1 to 50');

      final invalidHigh = ExamFormValidator.validate(
        title: 'Final',
        itemsText: '101',
        pointsText: '-2',
        passingText: '101',
        sheetMode: SheetMode.calibratedGrid,
        colsText: '7',
        rowsPerColText: '51',
        erasurePolicy: ErasurePolicyMode.limited,
        erasureLimitText: '51',
      );
      expect(invalidHigh.isValid, isFalse);
      expect(invalidHigh.titleError, isNull);
      expect(invalidHigh.itemsError, '1 to 100');
      expect(invalidHigh.pointsError, 'Must be > 0');
      expect(invalidHigh.passingError, '0 to 100');
      expect(invalidHigh.colsError, '1 to 6');
      expect(invalidHigh.rowsError, '5 to 50');
      expect(invalidHigh.erasureError, 'Enter 1 to 50');
    });

    test('accepts inclusive min/max bounds and ignores cols/rows outside grid modes', () {
      final minBounds = ExamFormValidator.validate(
        title: 'Quiz 1',
        itemsText: '1',
        pointsText: '0.5',
        passingText: '0',
        sheetMode: SheetMode.omr,
        colsText: '99',
        rowsPerColText: '2',
        erasurePolicy: ErasurePolicyMode.strict,
        erasureLimitText: '0',
      );
      expect(minBounds.isValid, isTrue);

      final maxBounds = ExamFormValidator.validate(
        title: 'Board Review',
        itemsText: '100',
        pointsText: '2',
        passingText: '100',
        sheetMode: SheetMode.freeSheetOcr,
        colsText: 'invalid',
        rowsPerColText: 'invalid',
        erasurePolicy: ErasurePolicyMode.limited,
        erasureLimitText: '50',
      );
      expect(maxBounds.isValid, isTrue);
      expect(maxBounds.parsedCols, 3);
      expect(maxBounds.parsedRows, 20);
      expect(maxBounds.parsedErasureLimit, 50);
    });
  });
}
