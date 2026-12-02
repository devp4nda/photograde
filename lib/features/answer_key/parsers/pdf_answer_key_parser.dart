import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf_pdf;

import '../answer_key_models.dart';
import 'answer_key_normalizer.dart';
import 'answer_key_parser.dart';

class PdfAnswerKeyParser implements AnswerKeyParser {
  const PdfAnswerKeyParser();

  static const ZLibDecoder _zlibDecoder = ZLibDecoder();
  static final RegExp _streamRegex = RegExp(
    r'stream\r?\n([\s\S]*?)\r?\nendstream',
    multiLine: true,
  );
  static final RegExp _tjSingleRegex = RegExp(r'\(([^()]*)\)\s*Tj');
  static final RegExp _tjArrayRegex = RegExp(r'\[([^\[\]]*)\]\s*TJ');
  static final RegExp _parenPartRegex = RegExp(r'\(([^()]*)\)');

  @override
  AnswerKeyFileFormat get format => AnswerKeyFileFormat.pdf;

  @override
  AnswerKeyParseResult parse({
    required Uint8List bytes,
    required String fileName,
    double defaultPoints = 1.0,
    int maxChoices = 5,
  }) {
    var extractedText = '';
    var pdfOpenFailed = false;

    try {
      final doc = sf_pdf.PdfDocument(inputBytes: bytes);
      try {
        final extractor = sf_pdf.PdfTextExtractor(doc);
        extractedText = extractor.extractText(layoutText: true);
        if (extractedText.trim().isEmpty) {
          extractedText = extractor.extractText();
        }
      } finally {
        doc.dispose();
      }
    } on Object catch (_) {
      pdfOpenFailed = true;
      extractedText = extractTextFallback(bytes);
    }

    if (extractedText.trim().isEmpty) {
      extractedText = extractTextFallback(bytes);
    }

    if (extractedText.trim().isEmpty) {
      return AnswerKeyParseResult(
        entries: const [],
        warnings: [
          ParseWarning(
            message: pdfOpenFailed
                ? 'Unable to read this PDF (it may be password-protected or corrupted). Try exporting a plain text PDF, DOCX, CSV, or XLSX file.'
                : 'No selectable text found in this PDF (it may be a scanned image PDF). Try exporting a text PDF, DOCX, CSV, or XLSX file.',
          ),
        ],
        format: AnswerKeyFileFormat.pdf,
        sourceFileName: fileName,
      );
    }

    final lines = const LineSplitter().convert(extractedText);
    final normalized = AnswerKeyNormalizer.fromLines(
      lines,
      defaultPoints: defaultPoints,
      maxChoices: maxChoices,
    );

    return AnswerKeyParseResult(
      entries: normalized.entries,
      warnings: normalized.warnings,
      format: AnswerKeyFileFormat.pdf,
      sourceFileName: fileName,
    );
  }

  /// Extracts text operators (`Tj` / `TJ`) from uncompressed or Flate-compressed PDF content streams.
  static String extractTextFallback(Uint8List bytes) {
    final raw = latin1.decode(bytes, allowInvalid: true);
    final out = StringBuffer();

    for (final match in _streamRegex.allMatches(raw)) {
      final chunk = match.group(1) ?? '';
      var decoded = chunk;
      try {
        final inflated = _zlibDecoder.decodeBytes(latin1.encode(chunk));
        decoded = latin1.decode(inflated, allowInvalid: true);
      } on Object catch (_) {
        // Keep raw uncompressed stream.
      }
      _collectTextOperators(decoded, out);
    }

    if (out.isEmpty) {
      _collectTextOperators(raw, out);
    }
    return out.toString();
  }

  static void _collectTextOperators(String content, StringBuffer out) {
    for (final line in const LineSplitter().convert(content)) {
      var foundOnLine = false;
      for (final m in _tjSingleRegex.allMatches(line)) {
        out.write(_unescapePdfString(m.group(1) ?? ''));
        out.write(' ');
        foundOnLine = true;
      }
      for (final m in _tjArrayRegex.allMatches(line)) {
        final inner = m.group(1) ?? '';
        for (final part in _parenPartRegex.allMatches(inner)) {
          out.write(_unescapePdfString(part.group(1) ?? ''));
        }
        out.write(' ');
        foundOnLine = true;
      }
      if (foundOnLine) out.writeln();
    }
  }

  static String _unescapePdfString(String input) {
    return input
        .replaceAll(r'\(', '(')
        .replaceAll(r'\)', ')')
        .replaceAll(r'\\', r'\');
  }
}
