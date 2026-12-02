import '../../core/models/enums.dart';

/// Normalized position of a single A–D/A–E bubble in fiducial coordinates `(u, v) in [0, 1]^2`.
///
/// `(0, 0)` is the center of the top-left fiducial square; `(1, 1)` is the center
/// of the bottom-right fiducial square.
class OmrBubbleSpec {
  const OmrBubbleSpec({
    required this.questionNumber,
    required this.choice,
    required this.u,
    required this.v,
    required this.radiusU,
    required this.radiusV,
  });

  final int questionNumber;
  final AnswerChoice choice;
  final double u;
  final double v;
  final double radiusU;
  final double radiusV;
}

/// Single-source-of-truth geometry shared by PDF generation and OMR vision scanning.
class OmrTemplateSpec {
  const OmrTemplateSpec._({
    required this.type,
    required this.choiceCount,
    required this.frameAspectRatio,
    required this.fiducialCenterInsetRatio,
    required this.fiducialSizeRatio,
    required this.bubbleRadiusU,
    required this.bubbleRadiusV,
    required this.colStartUs,
    required this.choiceStepU,
    required this.rowStartV,
    required this.rowStepV,
  });

  final OmrTemplateType type;
  final int choiceCount;

  /// Width / height ratio of the fiducial-bounded grid box (`innerW / innerH`).
  final double frameAspectRatio;

  /// Inset from PDF box edge to fiducial center as fraction of box width.
  final double fiducialCenterInsetRatio;

  /// Size of each solid black fiducial square as fraction of fiducial span.
  final double fiducialSizeRatio;

  final double bubbleRadiusU;
  final double bubbleRadiusV;
  final List<double> colStartUs;
  final double choiceStepU;
  final double rowStartV;
  final double rowStepV;

  static OmrTemplateSpec forType(
    OmrTemplateType type, {
    int choiceCount = 4,
  }) {
    final choices = choiceCount.clamp(4, 5);
    if (choices == 5) {
      return switch (type) {
        OmrTemplateType.items20 => const OmrTemplateSpec._(
          type: OmrTemplateType.items20,
          choiceCount: 5,
          frameAspectRatio: 0.86,
          fiducialCenterInsetRatio: 0.03,
          fiducialSizeRatio: 0.038,
          bubbleRadiusU: 0.022,
          bubbleRadiusV: 0.016,
          colStartUs: [0.30],
          choiceStepU: 0.11,
          rowStartV: 0.085,
          rowStepV: 0.0435,
        ),
        OmrTemplateType.items50 => const OmrTemplateSpec._(
          type: OmrTemplateType.items50,
          choiceCount: 5,
          frameAspectRatio: 0.86,
          fiducialCenterInsetRatio: 0.03,
          fiducialSizeRatio: 0.038,
          bubbleRadiusU: 0.0158,
          bubbleRadiusV: 0.0132,
          colStartUs: [0.16, 0.61],
          choiceStepU: 0.058,
          rowStartV: 0.075,
          rowStepV: 0.0355,
        ),
        OmrTemplateType.items100 => const OmrTemplateSpec._(
          type: OmrTemplateType.items100,
          choiceCount: 5,
          frameAspectRatio: 0.86,
          fiducialCenterInsetRatio: 0.03,
          fiducialSizeRatio: 0.038,
          bubbleRadiusU: 0.0112,
          bubbleRadiusV: 0.0112,
          colStartUs: [0.105, 0.345, 0.585, 0.825],
          choiceStepU: 0.030,
          rowStartV: 0.075,
          rowStepV: 0.0355,
        ),
      };
    }

    return switch (type) {
      OmrTemplateType.items20 => const OmrTemplateSpec._(
        type: OmrTemplateType.items20,
        choiceCount: 4,
        frameAspectRatio: 0.86,
        fiducialCenterInsetRatio: 0.03,
        fiducialSizeRatio: 0.038,
        bubbleRadiusU: 0.024,
        bubbleRadiusV: 0.017,
        colStartUs: [0.34],
        choiceStepU: 0.125,
        rowStartV: 0.085,
        rowStepV: 0.0435,
      ),
      OmrTemplateType.items50 => const OmrTemplateSpec._(
        type: OmrTemplateType.items50,
        choiceCount: 4,
        frameAspectRatio: 0.86,
        fiducialCenterInsetRatio: 0.03,
        fiducialSizeRatio: 0.038,
        bubbleRadiusU: 0.0175,
        bubbleRadiusV: 0.0138,
        colStartUs: [0.18, 0.64],
        choiceStepU: 0.068,
        rowStartV: 0.075,
        rowStepV: 0.0355,
      ),
      OmrTemplateType.items100 => const OmrTemplateSpec._(
        type: OmrTemplateType.items100,
        choiceCount: 4,
        frameAspectRatio: 0.86,
        fiducialCenterInsetRatio: 0.03,
        fiducialSizeRatio: 0.038,
        bubbleRadiusU: 0.0125,
        bubbleRadiusV: 0.0122,
        colStartUs: [0.115, 0.355, 0.595, 0.835],
        choiceStepU: 0.036,
        rowStartV: 0.075,
        rowStepV: 0.0355,
      ),
    };
  }

  /// Normalized center `(u, v)` of the question label for question [qNumber] (1-based).
  ({double u, double v}) questionLabelPosition(int qNumber) {
    RangeError.checkValueInInterval(qNumber, 1, type.maxItems, 'qNumber');
    final idx = qNumber - 1;
    final col = idx ~/ type.rowsPerColumn;
    final row = idx % type.rowsPerColumn;
    final startU = colStartUs[col];
    final labelOffset = switch (type) {
      OmrTemplateType.items20 => 0.11,
      OmrTemplateType.items50 => 0.072,
      OmrTemplateType.items100 => 0.045,
    };
    return (u: startU - labelOffset, v: rowStartV + row * rowStepV);
  }

  /// Generates all bubble specs for questions `1..activeItemCount`.
  List<OmrBubbleSpec> bubblesForItemCount(int activeItemCount) {
    final count = activeItemCount.clamp(1, type.maxItems);
    final activeChoices = AnswerChoice.forCount(choiceCount);
    final result = <OmrBubbleSpec>[];
    for (var q = 1; q <= count; q++) {
      final idx = q - 1;
      final col = idx ~/ type.rowsPerColumn;
      final row = idx % type.rowsPerColumn;
      final startU = colStartUs[col];
      final v = rowStartV + row * rowStepV;
      for (var c = 0; c < activeChoices.length; c++) {
        result.add(
          OmrBubbleSpec(
            questionNumber: q,
            choice: activeChoices[c],
            u: startU + c * choiceStepU,
            v: v,
            radiusU: bubbleRadiusU,
            radiusV: bubbleRadiusV,
          ),
        );
      }
    }
    return result;
  }
}
