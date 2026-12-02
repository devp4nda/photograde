import 'dart:isolate';
import 'dart:typed_data';

import '../../../core/errors/app_failure.dart';
import '../answer_key_models.dart';
import 'answer_key_parser.dart';
import 'csv_answer_key_parser.dart';
import 'docx_answer_key_parser.dart';
import 'excel_answer_key_parser.dart';
import 'markdown_answer_key_parser.dart';
import 'pdf_answer_key_parser.dart';

class AnswerKeyImportService {
  AnswerKeyImportService({
    List<AnswerKeyParser>? parsers,
    this.runInIsolate = true,
  }) : _parsers = {
         for (final p in (parsers ?? const [
           CsvAnswerKeyParser(),
           ExcelAnswerKeyParser(),
           MarkdownAnswerKeyParser(),
           DocxAnswerKeyParser(),
           PdfAnswerKeyParser(),
         ]))
           p.format: p,
       };

  final Map<AnswerKeyFileFormat, AnswerKeyParser> _parsers;
  final bool runInIsolate;

  Future<AnswerKeyParseResult> parseBytes({
    required Uint8List bytes,
    required String fileName,
    double defaultPoints = 1.0,
    int maxChoices = 5,
  }) async {
    final format = AnswerKeyFileFormat.fromFileName(fileName);
    if (format == null) {
      throw UnsupportedFileFormatFailure(
        'Unsupported answer key format for "$fileName". Supported formats: .docx, .pdf, .csv, .xlsx, .md',
      );
    }

    final parser = _parsers[format];
    if (parser == null) {
      throw UnsupportedFileFormatFailure(
        'No parser registered for ${format.label}.',
      );
    }

    if (runInIsolate) {
      return Isolate.run(
        () => parser.parse(
          bytes: bytes,
          fileName: fileName,
          defaultPoints: defaultPoints,
          maxChoices: maxChoices,
        ),
      );
    }

    return parser.parse(
      bytes: bytes,
      fileName: fileName,
      defaultPoints: defaultPoints,
      maxChoices: maxChoices,
    );
  }
}
