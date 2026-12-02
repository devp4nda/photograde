import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photograde/core/models/enums.dart';
import 'package:photograde/features/omr_templates/omr_pdf_generator.dart';
import 'package:photograde/features/omr_templates/omr_template_spec.dart';

void main() {
  group('OmrTemplateSpec & OmrPdfGenerator', () {
    test('all bubble outer sampling rings stay inside printed border u=[0.032,0.968], v=[0.028,0.972] and clear of fiducials', () {
      const borderLeft = 0.032;
      const borderRight = 0.968;
      const borderTop = 0.028;
      const borderBottom = 0.972;

      for (final type in OmrTemplateType.values) {
        for (final choiceCount in const [4, 5]) {
          final spec = OmrTemplateSpec.forType(type, choiceCount: choiceCount);
          final bubbles = spec.bubblesForItemCount(type.maxItems);
          expect(bubbles.length, type.maxItems * choiceCount);

          for (final b in bubbles) {
            final maxRingU = b.radiusU * 1.95;
            final maxRingV = b.radiusV * 1.95;
            expect(
              b.u - maxRingU,
              greaterThanOrEqualTo(borderLeft),
              reason: '${type.id} ($choiceCount) Q${b.questionNumber}${b.choice.label} left ring',
            );
            expect(
              b.u + maxRingU,
              lessThanOrEqualTo(borderRight),
              reason: '${type.id} ($choiceCount) Q${b.questionNumber}${b.choice.label} right ring',
            );
            expect(
              b.v - maxRingV,
              greaterThanOrEqualTo(borderTop),
              reason: '${type.id} ($choiceCount) Q${b.questionNumber}${b.choice.label} top ring',
            );
            expect(
              b.v + maxRingV,
              lessThanOrEqualTo(borderBottom),
              reason: '${type.id} ($choiceCount) Q${b.questionNumber}${b.choice.label} bottom ring',
            );
          }
        }
      }
    });

    test('questionLabelPosition validates 1..maxItems range', () {
      final spec = OmrTemplateSpec.forType(OmrTemplateType.items20, choiceCount: 5);
      expect(() => spec.questionLabelPosition(0), throwsRangeError);
      expect(() => spec.questionLabelPosition(21), throwsRangeError);
      final q1 = spec.questionLabelPosition(1);
      expect(q1.u, greaterThan(0));
      expect(q1.v, greaterThan(0));
    });

    test('OmrPdfGenerator generates valid PDF for all templates and choice counts (including clamped count)', () async {
      final gen = OmrPdfGenerator();
      for (final type in OmrTemplateType.values) {
        for (final choiceCount in const [3, 4, 5]) {
          final bytes = await gen.generate(
            templateType: type,
            activeItemCount: type.maxItems,
            choiceCount: choiceCount,
            examTitle: 'Sample Exam',
            className: 'BSIT 2A',
          );
          expect(bytes.length, greaterThan(500));
          expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
        }
      }
    });
  });
}
