import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import '../answer_key_models.dart';
import 'answer_key_normalizer.dart';
import 'answer_key_parser.dart';

class DocxAnswerKeyParser implements AnswerKeyParser {
  const DocxAnswerKeyParser();

  static final RegExp _leadingDigitRegex = RegExp(r'^\d');

  @override
  AnswerKeyFileFormat get format => AnswerKeyFileFormat.docx;

  @override
  AnswerKeyParseResult parse({
    required Uint8List bytes,
    required String fileName,
    double defaultPoints = 1.0,
    int maxChoices = 5,
  }) {
    late Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } on Object catch (_) {
      return AnswerKeyParseResult(
        entries: const [],
        warnings: const [
          ParseWarning(
            message:
                'Unable to open .docx file. Make sure it is a valid Word document.',
          ),
        ],
        format: AnswerKeyFileFormat.docx,
        sourceFileName: fileName,
      );
    }

    final docEntry = archive.files
        .where((f) => f.name == 'word/document.xml')
        .firstOrNull;
    if (docEntry == null) {
      return AnswerKeyParseResult(
        entries: const [],
        warnings: const [
          ParseWarning(
            message: 'Missing word/document.xml inside .docx archive.',
          ),
        ],
        format: AnswerKeyFileFormat.docx,
        sourceFileName: fileName,
      );
    }

    final xmlString = utf8.decode(
      docEntry.content as List<int>,
      allowMalformed: true,
    );
    final XmlDocument document;
    try {
      document = XmlDocument.parse(xmlString);
    } on Object catch (_) {
      return AnswerKeyParseResult(
        entries: const [],
        warnings: const [
          ParseWarning(
            message:
                'Could not parse Word document XML. Ensure this is a valid .docx file.',
          ),
        ],
        format: AnswerKeyFileFormat.docx,
        sourceFileName: fileName,
      );
    }

    AnswerKeyParseResult? firstTableFallback;
    for (final tbl in document.findAllElements('w:tbl')) {
      final tableRows = <List<String>>[];
      for (final tr in tbl.findAllElements('w:tr')) {
        final row = <String>[];
        for (final tc in tr.findAllElements('w:tc')) {
          final cellText = tc
              .findAllElements('w:t')
              .map((t) => t.innerText)
              .join()
              .trim();
          row.add(cellText);
        }
        if (row.any((c) => c.isNotEmpty)) {
          tableRows.add(row);
        }
      }
      if (tableRows.isEmpty) continue;

      final tableNormalized = AnswerKeyNormalizer.fromTableRows(
        tableRows,
        defaultPoints: defaultPoints,
        maxChoices: maxChoices,
      );
      final candidate = AnswerKeyParseResult(
        entries: tableNormalized.entries,
        warnings: tableNormalized.warnings,
        format: AnswerKeyFileFormat.docx,
        sourceFileName: fileName,
      );
      if (candidate.entries.isNotEmpty) return candidate;
      firstTableFallback ??= candidate;
    }

    final lines = <String>[];
    final listCounters = <String, int>{};
    for (final p in document.findAllElements('w:p')) {
      final insideTable = p.ancestors.any(
        (a) => a is XmlElement && a.name.qualified == 'w:tbl',
      );
      if (insideTable) continue;

      final numPr = p.findAllElements('w:numPr').firstOrNull;
      final text = p
          .findAllElements('w:t')
          .map((t) => t.innerText)
          .join()
          .trim();
      if (text.isEmpty) continue;
      if (numPr != null && !_leadingDigitRegex.hasMatch(text)) {
        final numId =
            numPr.findAllElements('w:numId').firstOrNull?.getAttribute('w:val') ??
            'default';
        final nextIdx = (listCounters[numId] ?? 0) + 1;
        listCounters[numId] = nextIdx;
        lines.add('$nextIdx. $text');
      } else {
        lines.add(text);
      }
    }

    final normalized = AnswerKeyNormalizer.fromLines(
      lines,
      defaultPoints: defaultPoints,
      maxChoices: maxChoices,
    );
    if (normalized.entries.isEmpty && firstTableFallback != null) {
      return firstTableFallback;
    }

    return AnswerKeyParseResult(
      entries: normalized.entries,
      warnings: normalized.warnings,
      format: AnswerKeyFileFormat.docx,
      sourceFileName: fileName,
    );
  }
}
