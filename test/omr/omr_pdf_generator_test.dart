import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photograde/core/models/enums.dart';
import 'package:photograde/features/omr_templates/omr_pdf_generator.dart';

void main() {
  group('OmrPdfGenerator', () {
    final generator = OmrPdfGenerator();

    for (final template in OmrTemplateType.values) {
      for (final choiceCount in [4, 5]) {
        test(
          'generates valid PDF bytes for ${template.name} with $choiceCount choices',
          () async {
            final bytes = await generator.generate(
              templateType: template,
              activeItemCount: template.maxItems,
              choiceCount: choiceCount,
              examTitle: 'Quiz ${template.maxItems} ($choiceCount choices)',
              className: 'CS-101',
              examDate: DateTime(2026, 5, 1),
            );

            expect(bytes.length, greaterThan(2000));
            final header = ascii.decode(bytes.sublist(0, 5), allowInvalid: true);
            expect(header, '%PDF-');

            final tail = ascii.decode(
              bytes.sublist(bytes.length - 32),
              allowInvalid: true,
            );
            expect(tail, contains('%%EOF'));
          },
        );
      }
    }
  });
}
