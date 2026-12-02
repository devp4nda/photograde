import '../../core/models/enums.dart';

enum AnswerKeyFileFormat {
  docx('docx', 'Word (.docx)'),
  pdf('pdf', 'PDF (.pdf)'),
  csv('csv', 'CSV (.csv)'),
  xlsx('xlsx', 'Excel (.xlsx)'),
  md('md', 'Markdown (.md)');

  const AnswerKeyFileFormat(this.extension, this.label);

  final String extension;
  final String label;

  static AnswerKeyFileFormat? fromFileName(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot < 0 || dot == fileName.length - 1) return null;
    final ext = fileName.substring(dot + 1).toLowerCase().trim();
    return switch (ext) {
      'docx' => AnswerKeyFileFormat.docx,
      'pdf' => AnswerKeyFileFormat.pdf,
      'csv' => AnswerKeyFileFormat.csv,
      'xlsx' => AnswerKeyFileFormat.xlsx,
      'md' || 'markdown' => AnswerKeyFileFormat.md,
      _ => null,
    };
  }
}

class ParsedAnswerEntry {
  const ParsedAnswerEntry({
    required this.questionNumber,
    required this.choice,
    required this.points,
  });

  final int questionNumber;
  final AnswerChoice choice;
  final double points;
}

class ParseWarning {
  const ParseWarning({
    required this.message,
    this.questionNumber,
  });

  final String message;
  final int? questionNumber;
}

class AnswerKeyParseResult {
  const AnswerKeyParseResult({
    required this.entries,
    required this.warnings,
    required this.format,
    required this.sourceFileName,
  });

  final List<ParsedAnswerEntry> entries;
  final List<ParseWarning> warnings;
  final AnswerKeyFileFormat format;
  final String sourceFileName;

  bool get hasEntries => entries.isNotEmpty;
}
