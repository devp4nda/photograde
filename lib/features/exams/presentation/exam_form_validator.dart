import '../../../core/models/enums.dart';

/// Erasure policy radio choices exposed on [ExamFormScreen].
enum ErasurePolicyMode { strict, limited, unlimited }

/// Result returned by [ExamFormValidator.validate].
class ExamFormValidationResult {
  const ExamFormValidationResult({
    this.titleError,
    this.itemsError,
    this.pointsError,
    this.passingError,
    this.colsError,
    this.rowsError,
    this.erasureError,
    this.parsedItems,
    this.parsedPoints,
    this.parsedPassing,
    this.parsedCols,
    this.parsedRows,
    this.parsedErasureLimit,
  });

  final String? titleError;
  final String? itemsError;
  final String? pointsError;
  final String? passingError;
  final String? colsError;
  final String? rowsError;
  final String? erasureError;

  final int? parsedItems;
  final double? parsedPoints;
  final double? parsedPassing;
  final int? parsedCols;
  final int? parsedRows;
  final int? parsedErasureLimit;

  bool get isValid =>
      titleError == null &&
      itemsError == null &&
      pointsError == null &&
      passingError == null &&
      colsError == null &&
      rowsError == null &&
      erasureError == null;
}

/// Pure validation helper for exam configuration inputs.
abstract final class ExamFormValidator {
  static ExamFormValidationResult validate({
    required String title,
    required String itemsText,
    required String pointsText,
    required String passingText,
    required SheetMode sheetMode,
    required String colsText,
    required String rowsPerColText,
    required ErasurePolicyMode erasurePolicy,
    required String erasureLimitText,
  }) {
    String? titleErr;
    String? itemsErr;
    String? pointsErr;
    String? passingErr;
    String? colsErr;
    String? rowsErr;
    String? erasureErr;

    if (title.trim().isEmpty) titleErr = 'Exam title is required';

    final items = int.tryParse(itemsText.trim());
    if (items == null || items < 1 || items > 100) {
      itemsErr = '1 to 100';
    }

    final pts = double.tryParse(pointsText.trim());
    if (pts == null || !pts.isFinite || pts <= 0) {
      pointsErr = 'Must be > 0';
    }

    final passing = double.tryParse(passingText.trim());
    if (passing == null || !passing.isFinite || passing < 0 || passing > 100) {
      passingErr = '0 to 100';
    }

    int? cols = int.tryParse(colsText.trim());
    int? rows = int.tryParse(rowsPerColText.trim());
    if (sheetMode == SheetMode.borderedColumns ||
        sheetMode == SheetMode.calibratedGrid) {
      if (cols == null || cols < 1 || cols > 6) colsErr = '1 to 6';
      if (rows == null || rows < 5 || rows > 50) rowsErr = '5 to 50';
    } else {
      cols ??= 3;
      rows ??= 20;
    }

    int? lim;
    if (erasurePolicy == ErasurePolicyMode.limited) {
      lim = int.tryParse(erasureLimitText.trim());
      if (lim == null || lim < 1 || lim > 50) {
        erasureErr = 'Enter 1 to 50';
      }
    }

    return ExamFormValidationResult(
      titleError: titleErr,
      itemsError: itemsErr,
      pointsError: pointsErr,
      passingError: passingErr,
      colsError: colsErr,
      rowsError: rowsErr,
      erasureError: erasureErr,
      parsedItems: items,
      parsedPoints: pts,
      parsedPassing: passing,
      parsedCols: cols,
      parsedRows: rows,
      parsedErasureLimit: lim,
    );
  }
}
