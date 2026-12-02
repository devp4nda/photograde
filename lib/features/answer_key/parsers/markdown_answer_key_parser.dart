import 'dart:convert';
import 'dart:typed_data';

import '../../../core/io/tabular_file_reader.dart';
import '../answer_key_models.dart';
import 'answer_key_normalizer.dart';
import 'answer_key_parser.dart';

class MarkdownAnswerKeyParser implements AnswerKeyParser {
  const MarkdownAnswerKeyParser();

  static final RegExp _mdFormatRegex = RegExp(r'[*_`]');
  static final RegExp _mdSeparatorRegex = RegExp(r'^:?-{2,}:?$');

  @override
  AnswerKeyFileFormat get format => AnswerKeyFileFormat.md;

  @override
  AnswerKeyParseResult parse({
    required Uint8List bytes,
    required String fileName,
    double defaultPoints = 1.0,
    int maxChoices = 5,
  }) {
    final content = TabularFileReader.decodeUtf8StripBom(bytes);
    final lines = const LineSplitter().convert(content);

    final tableRows = <List<String>>[];
    final looseLines = <String>[];

    for (final raw in lines) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;

      if (trimmed.startsWith('|') && trimmed.endsWith('|')) {
        final cells = trimmed
            .substring(1, trimmed.length - 1)
            .split('|')
            .map((c) => c.replaceAll(_mdFormatRegex, '').trim())
            .toList();
        final isSeparator = cells.every(
          (c) => _mdSeparatorRegex.hasMatch(c) || c.isEmpty,
        );
        if (!isSeparator) {
          tableRows.add(cells);
        }
      } else {
        looseLines.add(trimmed);
      }
    }

    final normalized = AnswerKeyNormalizer.fromTableOrLines(
      tableRows: tableRows,
      lines: looseLines,
      defaultPoints: defaultPoints,
      maxChoices: maxChoices,
    );
    return AnswerKeyParseResult(
      entries: normalized.entries,
      warnings: normalized.warnings,
      format: AnswerKeyFileFormat.md,
      sourceFileName: fileName,
    );
  }
}
