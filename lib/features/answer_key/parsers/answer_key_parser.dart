import 'dart:typed_data';

import '../answer_key_models.dart';

/// Common offline contract implemented by all answer-key format parsers.
abstract interface class AnswerKeyParser {
  AnswerKeyFileFormat get format;

  AnswerKeyParseResult parse({
    required Uint8List bytes,
    required String fileName,
    double defaultPoints = 1.0,
    int maxChoices = 5,
  });
}
