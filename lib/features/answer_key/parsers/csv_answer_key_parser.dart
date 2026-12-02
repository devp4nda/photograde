import 'dart:typed_data';

import '../../../core/io/tabular_file_reader.dart';
import '../answer_key_models.dart';
import 'answer_key_normalizer.dart';
import 'answer_key_parser.dart';

class CsvAnswerKeyParser implements AnswerKeyParser {
  const CsvAnswerKeyParser();

  @override
  AnswerKeyFileFormat get format => AnswerKeyFileFormat.csv;

  @override
  AnswerKeyParseResult parse({
    required Uint8List bytes,
    required String fileName,
    double defaultPoints = 1.0,
    int maxChoices = 5,
  }) {
    final stringRows = TabularFileReader.readCsvRows(bytes);
    final normalized = AnswerKeyNormalizer.fromTableRows(
      stringRows,
      defaultPoints: defaultPoints,
      maxChoices: maxChoices,
    );

    return AnswerKeyParseResult(
      entries: normalized.entries,
      warnings: normalized.warnings,
      format: AnswerKeyFileFormat.csv,
      sourceFileName: fileName,
    );
  }
}
