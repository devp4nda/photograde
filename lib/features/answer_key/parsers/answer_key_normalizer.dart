import '../../../core/io/tabular_file_reader.dart';
import '../../../core/models/enums.dart';
import '../answer_key_models.dart';

/// Normalizes extracted text lines or tabular rows into validated A–D / A–E items.
class AnswerKeyNormalizer {
  static final RegExp _multiPairRegex = RegExp(
    r'(?:^|[\s;|])(?:Q|No\.?|Item|#)?\s*(\d{1,3})\s*(?:[.):\-]+|\s)\s*[*_`]*([A-Za-z])[*_`]*'
    r'(?:\s*(?:\(|\[)?\s*(\d+(?:\.\d+)?)\s*(?:(?:pts?|points?)\.?)?\s*(?:\)|\])?)?(?=$|\s|[,;|])',
    caseSensitive: false,
  );

  static final RegExp _singleLineWithBodyRegex = RegExp(
    r'^\s*(?:[-*+]\s*)?(?:Q|No\.?|Item|#)?\s*(\d{1,3})\s*[.):\-]+\s*(.+?)\s*$',
    caseSensitive: false,
  );

  static final RegExp _choiceWithOptionalPointsRegex = RegExp(
    r'^[*_`(\[]*([A-Za-z])[*_`)\]]*(?:\s*(?:\(|\[|,|:)?\s*(\d+(?:\.\d+)?)\s*(?:(?:pts?|points?)\.?)?\s*(?:\)|\])?)?$',
    caseSensitive: false,
  );

  static final RegExp _leadingChoiceRegex = RegExp(
    r'^[*_`]*([A-Ea-e])[*_`]*\s*(?:[.\-):]\s+.+|\(\s*(\d+(?:\.\d+)?)\s*(?:(?:pts?|points?)\.?)?\s*\).*)$',
  );

  static final RegExp _qPrefixRegex = RegExp(
    r'^(?:Q|No\.?|Item|#)\s*',
    caseSensitive: false,
  );

  static final RegExp _qSuffixRegex = RegExp(r'[.):]+$');
  static final RegExp _markdownFormatRegex = RegExp(r'[*_`]');
  static final RegExp _numericPointRegex = RegExp(r'\d+(?:\.\d+)?');
  static final RegExp _separatorLineRegex = RegExp(r'^[-_=|`:\s]+$');
  static final RegExp _hasDigitRegex = RegExp(r'\d');

  static ({List<ParsedAnswerEntry> entries, List<ParseWarning> warnings})
  fromTableOrLines({
    required List<List<String>> tableRows,
    required List<String> lines,
    double defaultPoints = 1.0,
    int maxChoices = 5,
  }) {
    ({List<ParsedAnswerEntry> entries, List<ParseWarning> warnings})? tableRes;
    if (tableRows.isNotEmpty) {
      tableRes = fromTableRows(
        tableRows,
        defaultPoints: defaultPoints,
        maxChoices: maxChoices,
      );
      if (tableRes.entries.isNotEmpty) return tableRes;
    }

    if (lines.isNotEmpty) {
      final lineRes = fromLines(
        lines,
        defaultPoints: defaultPoints,
        maxChoices: maxChoices,
      );
      if (lineRes.entries.isNotEmpty || tableRes == null) {
        return lineRes;
      }
    }

    return tableRes ??
        (
          entries: const [],
          warnings: [
            ParseWarning(
              message:
                  'No multiple-choice (${AnswerChoice.rangeLabel(maxChoices)}) answers could be recognized in this file.',
            ),
          ],
        );
  }

  static ({List<ParsedAnswerEntry> entries, List<ParseWarning> warnings})
  fromLines(
    List<String> rawLines, {
    double defaultPoints = 1.0,
    int maxChoices = 5,
  }) {
    final byQuestion = <int, ParsedAnswerEntry>{};
    final warnings = <ParseWarning>[];
    final safeDefaultPts = defaultPoints > 0 ? defaultPoints : 1.0;

    for (final raw in rawLines) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      if (_isHeaderOrSeparator(line)) continue;

      final multiMatches = _multiPairRegex.allMatches(line).toList();
      if (multiMatches.length > 1) {
        for (final match in multiMatches) {
          final qNum = int.tryParse(match.group(1) ?? '');
          final letter = match.group(2) ?? '';
          final pts = double.tryParse(match.group(3) ?? '') ?? safeDefaultPts;
          if (qNum == null || qNum <= 0) continue;
          _recordToken(
            qNum: qNum,
            rawAnswer: letter,
            points: pts,
            defaultPoints: safeDefaultPts,
            maxChoices: maxChoices,
            byQuestion: byQuestion,
            warnings: warnings,
          );
        }
        continue;
      }

      final lineMatch = _singleLineWithBodyRegex.firstMatch(line);
      if (lineMatch != null) {
        final qNum = int.tryParse(lineMatch.group(1) ?? '');
        final body = (lineMatch.group(2) ?? '').trim();
        if (qNum == null || qNum <= 0) continue;

        final tokenMatch = _choiceWithOptionalPointsRegex.firstMatch(body);
        if (tokenMatch != null) {
          final letter = tokenMatch.group(1) ?? '';
          final pts =
              double.tryParse(tokenMatch.group(2) ?? '') ?? safeDefaultPts;
          _recordToken(
            qNum: qNum,
            rawAnswer: letter,
            points: pts,
            defaultPoints: safeDefaultPts,
            maxChoices: maxChoices,
            byQuestion: byQuestion,
            warnings: warnings,
          );
        } else {
          final leadingChoice = _leadingChoiceRegex.firstMatch(body);
          if (leadingChoice != null && body.length <= 45) {
            final letter = leadingChoice.group(1)!;
            final pts =
                double.tryParse(leadingChoice.group(2) ?? '') ?? safeDefaultPts;
            _recordToken(
              qNum: qNum,
              rawAnswer: letter,
              points: pts,
              defaultPoints: safeDefaultPts,
              maxChoices: maxChoices,
              byQuestion: byQuestion,
              warnings: warnings,
            );
          } else {
            warnings.add(
              ParseWarning(
                questionNumber: qNum,
                message:
                    'Item $qNum skipped: "$body" is not an ${AnswerChoice.rangeLabel(maxChoices)} choice (open-ended answers are excluded).',
              ),
            );
          }
        }
      }
    }

    return _finalize(byQuestion, warnings, maxChoices: maxChoices);
  }

  static ({List<ParsedAnswerEntry> entries, List<ParseWarning> warnings})
  fromTableRows(
    List<List<String>> rows, {
    double defaultPoints = 1.0,
    int maxChoices = 5,
  }) {
    final cleanedRows = rows
        .map((r) => r.map((c) => c.trim()).toList())
        .where((r) => r.any((c) => c.isNotEmpty))
        .toList();

    if (cleanedRows.isEmpty) {
      return (
        entries: const [],
        warnings: const [ParseWarning(message: 'No table rows found.')],
      );
    }

    final header = TabularHeaderDetector.detectAnswerKeyColumns(cleanedRows);
    if (!header.matchedHeader && cleanedRows.first.length == 1) {
      return fromLines(
        cleanedRows.map((r) => r.first).toList(),
        defaultPoints: defaultPoints,
        maxChoices: maxChoices,
      );
    }

    final byQuestion = <int, ParsedAnswerEntry>{};
    final warnings = <ParseWarning>[];
    final safeDefaultPts = defaultPoints > 0 ? defaultPoints : 1.0;

    for (var i = header.startIndex; i < cleanedRows.length; i++) {
      final row = cleanedRows[i];
      if (row.length <= header.qCol || row.length <= header.aCol) continue;

      final qRaw = row[header.qCol]
          .replaceAll(_qPrefixRegex, '')
          .replaceAll(_qSuffixRegex, '')
          .trim();
      final qNum = int.tryParse(qRaw);
      if (qNum == null || qNum <= 0) {
        if (i == 0 && !header.matchedHeader) continue;
        warnings.add(
          ParseWarning(
            message:
                'Row ${i + 1} skipped: invalid question number "${row[header.qCol]}".',
          ),
        );
        continue;
      }

      final ansRaw = row[header.aCol].replaceAll(_markdownFormatRegex, '').trim();
      var pts = safeDefaultPts;
      final pCol = header.pCol;
      if (pCol != null && pCol < row.length && row[pCol].isNotEmpty) {
        final match = _numericPointRegex.firstMatch(row[pCol]);
        final parsedPts = match == null ? null : double.tryParse(match.group(0)!);
        if (parsedPts != null && parsedPts > 0) {
          pts = parsedPts;
        }
      }

      _recordToken(
        qNum: qNum,
        rawAnswer: ansRaw,
        points: pts,
        defaultPoints: safeDefaultPts,
        maxChoices: maxChoices,
        byQuestion: byQuestion,
        warnings: warnings,
      );
    }

    return _finalize(byQuestion, warnings, maxChoices: maxChoices);
  }

  static void _recordToken({
    required int qNum,
    required String rawAnswer,
    required double points,
    required double defaultPoints,
    required int maxChoices,
    required Map<int, ParsedAnswerEntry> byQuestion,
    required List<ParseWarning> warnings,
  }) {
    final choice = AnswerChoice.tryParse(rawAnswer, maxChoices: maxChoices);
    if (choice == null) {
      final rangeLabel = AnswerChoice.rangeLabel(maxChoices);
      warnings.add(
        ParseWarning(
          questionNumber: qNum,
          message:
              'Item $qNum skipped: "$rawAnswer" is not a valid $rangeLabel answer.',
        ),
      );
      return;
    }
    if (byQuestion.containsKey(qNum)) {
      warnings.add(
        ParseWarning(
          questionNumber: qNum,
          message: 'Duplicate entry for item $qNum; kept ${choice.label}.',
        ),
      );
    }
    byQuestion[qNum] = ParsedAnswerEntry(
      questionNumber: qNum,
      choice: choice,
      points: points > 0 ? points : defaultPoints,
    );
  }

  static ({List<ParsedAnswerEntry> entries, List<ParseWarning> warnings})
  _finalize(
    Map<int, ParsedAnswerEntry> byQuestion,
    List<ParseWarning> warnings, {
    required int maxChoices,
  }) {
    final sortedKeys = byQuestion.keys.toList()..sort();
    final entries = sortedKeys.map((k) => byQuestion[k]!).toList();

    if (sortedKeys.isNotEmpty) {
      final maxQ = sortedKeys.last;
      final missing = <int>[];
      for (var q = 1; q <= maxQ; q++) {
        if (!byQuestion.containsKey(q)) missing.add(q);
      }
      if (missing.isNotEmpty) {
        final preview = missing.take(8).join(', ');
        final suffix = missing.length > 8 ? '...' : '';
        warnings.add(
          ParseWarning(
            message:
                'Missing question number(s) in sequence 1–$maxQ: $preview$suffix',
          ),
        );
      }
    } else if (warnings.isEmpty) {
      final rangeLabel = AnswerChoice.rangeLabel(maxChoices);
      warnings.add(
        ParseWarning(
          message:
              'No multiple-choice ($rangeLabel) answers could be recognized in this file.',
        ),
      );
    }

    return (entries: entries, warnings: warnings);
  }

  static bool _isHeaderOrSeparator(String line) {
    final lower = line.toLowerCase();
    if (_separatorLineRegex.hasMatch(line)) return true;
    if (lower.startsWith('# ') || lower.startsWith('## ')) return true;
    if (lower.contains('answer key') && !_hasDigitRegex.hasMatch(lower)) {
      return true;
    }
    return false;
  }
}
