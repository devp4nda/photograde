import 'dart:typed_data';

import '../../../core/errors/app_failure.dart';
import '../../../core/io/tabular_file_reader.dart';
import '../answer_key_models.dart';
import 'answer_key_normalizer.dart';
import 'answer_key_parser.dart';

class ExcelAnswerKeyParser implements AnswerKeyParser {
  const ExcelAnswerKeyParser();

  @override
  AnswerKeyFileFormat get format => AnswerKeyFileFormat.xlsx;

  @override
  AnswerKeyParseResult parse({
    required Uint8List bytes,
    required String fileName,
    double defaultPoints = 1.0,
    int maxChoices = 5,
  }) {
    final List<List<List<String>>> sheets;
    try {
      sheets = TabularFileReader.readExcelSheets(bytes);
    } on CorruptFileFailure catch (f) {
      return AnswerKeyParseResult(
        entries: const [],
        warnings: [ParseWarning(message: f.userMessage)],
        format: AnswerKeyFileFormat.xlsx,
        sourceFileName: fileName,
      );
    }

    if (sheets.isEmpty) {
      return AnswerKeyParseResult(
        entries: const [],
        warnings: const [
          ParseWarning(message: 'No populated rows found in Excel workbook.'),
        ],
        format: AnswerKeyFileFormat.xlsx,
        sourceFileName: fileName,
      );
    }

    AnswerKeyParseResult? firstFallback;
    for (final stringRows in sheets) {
      final normalized = AnswerKeyNormalizer.fromTableRows(
        stringRows,
        defaultPoints: defaultPoints,
        maxChoices: maxChoices,
      );
      final candidate = AnswerKeyParseResult(
        entries: normalized.entries,
        warnings: normalized.warnings,
        format: AnswerKeyFileFormat.xlsx,
        sourceFileName: fileName,
      );
      if (candidate.entries.isNotEmpty) return candidate;
      firstFallback ??= candidate;
    }

    return firstFallback!;
  }
}
