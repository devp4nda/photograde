import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:excel/excel.dart';

import '../errors/app_failure.dart';

/// Shared offline reader utilities for CSV, UTF-8 text, and XLSX spreadsheets.
class TabularFileReader {
  const TabularFileReader._();

  /// Decodes UTF-8 bytes (allowing malformed sequences) and strips a leading BOM.
  static String decodeUtf8StripBom(Uint8List bytes) {
    var content = utf8.decode(bytes, allowMalformed: true);
    if (content.startsWith('\uFEFF')) {
      content = content.substring(1);
    }
    return content;
  }

  /// Parses CSV bytes into trimmed string rows, skipping blank lines.
  static List<List<String>> readCsvRows(Uint8List bytes) {
    final content = decodeUtf8StripBom(bytes);
    final rows = Csv(autoDetect: true, skipEmptyLines: true).decode(content);
    return rows
        .map((row) => row.map((cell) => cell?.toString().trim() ?? '').toList())
        .where((row) => row.any((cell) => cell.isNotEmpty))
        .toList();
  }

  /// Decodes an `.xlsx` workbook into per-sheet cleaned string row matrices.
  ///
  /// Throws [CorruptFileFailure] if [bytes] is not a readable `.xlsx` archive.
  static List<List<List<String>>> readExcelSheets(Uint8List bytes) {
    final Excel workbook;
    try {
      workbook = Excel.decodeBytes(bytes);
    } catch (e, st) {
      throw CorruptFileFailure(
        'Unable to open .xlsx file. Make sure it is a valid Excel (.xlsx) workbook.',
        cause: e,
        stackTrace: st,
      );
    }

    final sheets = <List<List<String>>>[];
    for (final sheet in workbook.tables.values) {
      if (sheet.rows.isEmpty) continue;
      final stringRows = sheet.rows
          .map(
            (row) => row
                .map((cell) => excelCellToString(cell?.value).trim())
                .toList(),
          )
          .where((row) => row.any((cell) => cell.isNotEmpty))
          .toList();
      if (stringRows.isNotEmpty) {
        sheets.add(stringRows);
      }
    }
    return sheets;
  }

  /// Extracts normalized text from any `package:excel` [CellValue].
  static String excelCellToString(CellValue? value) {
    return switch (value) {
      null => '',
      TextCellValue(:final value) => value.toString(),
      IntCellValue(:final value) => value.toString(),
      DoubleCellValue(:final value) =>
        value == value.roundToDouble()
            ? value.toInt().toString()
            : value.toString(),
      BoolCellValue(:final value) => value.toString(),
      FormulaCellValue(:final formula) => formula,
      DateCellValue(:final year, :final month, :final day) =>
        '$year-$month-$day',
      DateTimeCellValue(:final year, :final month, :final day) =>
        '$year-$month-$day',
      TimeCellValue(:final hour, :final minute) => '$hour:$minute',
    };
  }
}

/// Disjoint header-row detection for student rosters and answer keys.
class TabularHeaderDetector {
  const TabularHeaderDetector._();

  static final RegExp _rosterCodeHeaderRegex = RegExp(
    r'\b(id|code|lrn|student\s*no\.?|student\s*#|number)\b',
  );

  static ({int startIndex, int nameCol, int? codeCol}) detectRosterColumns(
    List<List<String>> cleanedRows, {
    int maxHeaderScanRows = 5,
  }) {
    if (cleanedRows.isEmpty) {
      return (startIndex: 0, nameCol: 0, codeCol: null);
    }

    final scanLimit = cleanedRows.length < maxHeaderScanRows
        ? cleanedRows.length
        : maxHeaderScanRows;

    for (var rIdx = 0; rIdx < scanLimit; rIdx++) {
      final candidate = cleanedRows[rIdx]
          .map((e) => e.toLowerCase().trim())
          .toList();
      final headerCode = candidate.indexWhere(_rosterCodeHeaderRegex.hasMatch);

      var headerName = -1;
      for (var i = 0; i < candidate.length; i++) {
        if (i == headerCode) continue;
        if (candidate[i].contains('name') || candidate[i].contains('learner')) {
          headerName = i;
          break;
        }
      }
      if (headerName < 0) {
        for (var i = 0; i < candidate.length; i++) {
          if (i == headerCode) continue;
          if (candidate[i].contains('student')) {
            headerName = i;
            break;
          }
        }
      }

      if (headerCode >= 0 || headerName >= 0) {
        final codeCol = headerCode >= 0 ? headerCode : null;
        final int nameCol;
        if (headerName >= 0) {
          nameCol = headerName;
        } else if (headerCode == 0 && candidate.length >= 2) {
          nameCol = 1;
        } else {
          nameCol = 0;
        }
        return (startIndex: rIdx + 1, nameCol: nameCol, codeCol: codeCol);
      }
    }

    return (
      startIndex: 0,
      nameCol: cleanedRows.first.length >= 2 ? 1 : 0,
      codeCol: cleanedRows.first.length >= 2 ? 0 : null,
    );
  }

  static ({
    int startIndex,
    int qCol,
    int aCol,
    int? pCol,
    bool matchedHeader,
  })
  detectAnswerKeyColumns(
    List<List<String>> cleanedRows, {
    int maxHeaderScanRows = 5,
  }) {
    if (cleanedRows.isEmpty) {
      return (
        startIndex: 0,
        qCol: 0,
        aCol: 1,
        pCol: null,
        matchedHeader: false,
      );
    }

    final scanLimit = cleanedRows.length < maxHeaderScanRows
        ? cleanedRows.length
        : maxHeaderScanRows;

    for (var rIdx = 0; rIdx < scanLimit; rIdx++) {
      final candidate = cleanedRows[rIdx]
          .map((e) => e.toLowerCase().trim())
          .toList();
      final headerQ = candidate.indexWhere(
        (h) =>
            h == 'q' ||
            h == 'no' ||
            h == 'no.' ||
            h == '#' ||
            h.contains('question') ||
            h.contains('item') ||
            h.contains('number'),
      );
      final headerA = candidate.indexWhere(
        (h) =>
            h.contains('answer') ||
            h.contains('key') ||
            h.contains('choice') ||
            h.contains('correct'),
      );
      final headerP = candidate.indexWhere(
        (h) =>
            h.contains('point') ||
            h.contains('pts') ||
            h.contains('weight') ||
            h.contains('score'),
      );

      if (headerQ >= 0 && headerA >= 0 && headerQ != headerA) {
        return (
          startIndex: rIdx + 1,
          qCol: headerQ,
          aCol: headerA,
          pCol: headerP >= 0 && headerP != headerQ && headerP != headerA
              ? headerP
              : null,
          matchedHeader: true,
        );
      }
    }

    return (
      startIndex: 0,
      qCol: 0,
      aCol: 1,
      pCol: cleanedRows.first.length >= 3 ? 2 : null,
      matchedHeader: false,
    );
  }
}
