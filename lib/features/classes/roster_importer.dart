import 'dart:typed_data';

import '../../core/errors/app_failure.dart';
import '../../core/io/tabular_file_reader.dart';

class RosterImportService {
  static List<({String studentCode, String fullName})> parseFile({
    required Uint8List bytes,
    required String fileName,
  }) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.csv')) {
      return _normalizeRows(TabularFileReader.readCsvRows(bytes));
    }
    if (lower.endsWith('.xlsx')) {
      final sheets = TabularFileReader.readExcelSheets(bytes);
      for (final rows in sheets) {
        final parsed = _normalizeRows(rows);
        if (parsed.isNotEmpty) return parsed;
      }
      return const [];
    }
    if (lower.endsWith('.xls')) {
      throw const UnsupportedFileFormatFailure(
        'Legacy .xls files are not supported. Please save the roster as .xlsx or .csv and try again.',
      );
    }
    throw UnsupportedFileFormatFailure(
      'Unsupported roster file "$fileName". Please choose a .csv or .xlsx file.',
    );
  }

  static List<({String studentCode, String fullName})> _normalizeRows(
    List<List<String>> cleaned,
  ) {
    if (cleaned.isEmpty) return const [];

    final cols = TabularHeaderDetector.detectRosterColumns(cleaned);
    final results = <({String studentCode, String fullName})>[];

    for (var i = cols.startIndex; i < cleaned.length; i++) {
      final row = cleaned[i];
      if (cols.nameCol >= row.length) continue;
      final name = row[cols.nameCol].trim();
      if (name.isEmpty) continue;
      final codeCol = cols.codeCol;
      final code = (codeCol != null && codeCol < row.length)
          ? row[codeCol].trim()
          : '';
      results.add((studentCode: code, fullName: name));
    }
    return results;
  }
}
