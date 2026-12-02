import 'dart:math' as math;

import '../../../core/models/enums.dart';
import '../models/scan_models.dart';
import 'bordered_scanner_config.dart';

/// Raw photometry and location scores measured across a single exam question row.
class RawRowMeasurement {
  const RawRowMeasurement({
    required this.questionNumber,
    required this.fillScores,
    required this.crossOutScores,
    required this.bubbleCenters,
  });

  final int questionNumber;
  final Map<AnswerChoice, double> fillScores;
  final Map<AnswerChoice, double> crossOutScores;
  final Map<AnswerChoice, Point2D> bubbleCenters;
}

/// Self-calibrates empty vs shaded thresholds per sheet so light pencil and dark pen classify cleanly.
abstract final class SelfCalibratedRowClassifier {
  static List<DetectedOmrItem> classifyAll(
    List<RawRowMeasurement> rows, {
    RowClassificationConfig config = const RowClassificationConfig(),
  }) {
    if (rows.isEmpty) return const [];

    final emptySamples = <double>[];
    final candidateShaded = <double>[];

    for (final row in rows) {
      final vals = row.fillScores.values.toList()..sort();
      final emptyTake = math.max(1, vals.length - 2);
      for (var i = 0; i < emptyTake; i++) {
        emptySamples.add(vals[i]);
      }
    }

    emptySamples.sort();
    final emptyMedian = emptySamples[emptySamples.length ~/ 2];
    final emptyP90 = emptySamples[(emptySamples.length * 0.90).floor()];
    final emptySpread = math.max(0.025, emptyP90 - emptyMedian);
    final noiseCeiling = emptyMedian + math.max(0.075, emptySpread * 2.8);

    for (final row in rows) {
      final vals = row.fillScores.values.toList()
        ..sort((a, b) => b.compareTo(a));
      if (vals.length >= 2 &&
          vals[0] >= noiseCeiling &&
          (vals[0] - vals[1]) >= 0.08) {
        candidateShaded.add(vals[0]);
      }
    }

    double shadedMedian;
    if (candidateShaded.length >= 4) {
      candidateShaded.sort();
      shadedMedian = candidateShaded[candidateShaded.length ~/ 2];
    } else {
      shadedMedian = math.max(
        config.fallbackShadedMedianMin,
        emptyMedian + config.fallbackShadedDelta,
      );
    }

    final span = math.max(config.minSpan, shadedMedian - emptyMedian);
    var blankThreshold = (emptyMedian + span * 0.34)
        .clamp(math.min(noiseCeiling, 0.25), 0.27)
        .toDouble();
    if (candidateShaded.length < 4) {
      blankThreshold = math.max(
        blankThreshold,
        math.min(0.27, emptyP90 + 0.075),
      );
    }
    final solidThreshold = (emptyMedian + span * 0.42)
        .clamp(blankThreshold + 0.015, 0.32)
        .toDouble();
    final partialDarkThreshold = (emptyMedian + span * 0.46)
        .clamp(solidThreshold, 0.34)
        .toDouble();
    final secondSolidCutoff = math.max(
      emptyMedian + 0.19,
      (emptyMedian + span * 0.58)
          .clamp(partialDarkThreshold + 0.04, 0.40)
          .toDouble(),
    );
    final minMargin = (span * 0.22).clamp(0.07, 0.12).toDouble();

    return rows
        .map(
          (r) => _classifyRow(
            row: r,
            blankThreshold: blankThreshold,
            solidThreshold: solidThreshold,
            partialDarkThreshold: partialDarkThreshold,
            secondSolidCutoff: secondSolidCutoff,
            minMargin: minMargin,
            crossOutCutoff: config.crossOutCutoff,
          ),
        )
        .toList();
  }

  static DetectedOmrItem _classifyRow({
    required RawRowMeasurement row,
    required double blankThreshold,
    required double solidThreshold,
    required double partialDarkThreshold,
    required double secondSolidCutoff,
    required double minMargin,
    required double crossOutCutoff,
  }) {
    final sorted = row.fillScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final best = sorted[0];
    final second = sorted[1];
    final margin = best.value - second.value;

    if (best.value < blankThreshold ||
        (best.value < solidThreshold + 0.03 && margin < minMargin * 0.85)) {
      return DetectedOmrItem(
        questionNumber: row.questionNumber,
        detectedChoice: null,
        status: ResponseStatus.blank,
        confidence: (1.0 - best.value / math.max(0.15, solidThreshold + 0.04))
            .clamp(0.5, 1.0),
        fillScores: row.fillScores,
        crossOutScores: row.crossOutScores,
        bubbleCenters: row.bubbleCenters,
      );
    }

    final darkened = sorted
        .where((e) => e.value >= partialDarkThreshold)
        .toList();
    final bestCross = row.crossOutScores[best.key] ?? 0.0;

    if (best.value >= solidThreshold &&
        margin >= math.max(0.18, minMargin * 2.0) &&
        bestCross < crossOutCutoff) {
      return DetectedOmrItem(
        questionNumber: row.questionNumber,
        detectedChoice: best.key,
        status: ResponseStatus.detected,
        confidence: ((best.value - 0.12) * 1.4 + margin).clamp(0.75, 0.99),
        fillScores: row.fillScores,
        crossOutScores: row.crossOutScores,
        bubbleCenters: row.bubbleCenters,
      );
    }

    if (darkened.length >= 2 &&
        (second.value >= secondSolidCutoff || margin < minMargin)) {
      final cleanCandidates = darkened
          .where(
            (e) =>
                e.value >= solidThreshold &&
                (row.crossOutScores[e.key] ?? 0) < crossOutCutoff,
          )
          .toList();

      if (cleanCandidates.length == 1 &&
          (cleanCandidates.first.value - second.value >= 0.08 ||
              (row.crossOutScores[second.key] ?? 0) >= crossOutCutoff)) {
        return DetectedOmrItem(
          questionNumber: row.questionNumber,
          detectedChoice: cleanCandidates.first.key,
          status: ResponseStatus.erasureDetected,
          confidence: 0.60,
          fillScores: row.fillScores,
          crossOutScores: row.crossOutScores,
          bubbleCenters: row.bubbleCenters,
          hasErasure: true,
        );
      }

      return DetectedOmrItem(
        questionNumber: row.questionNumber,
        detectedChoice: null,
        status: ResponseStatus.multiple,
        confidence: 0.25,
        fillScores: row.fillScores,
        crossOutScores: row.crossOutScores,
        bubbleCenters: row.bubbleCenters,
        hasErasure: true,
      );
    }

    if (best.value >= solidThreshold && bestCross >= crossOutCutoff) {
      return DetectedOmrItem(
        questionNumber: row.questionNumber,
        detectedChoice: null,
        status: ResponseStatus.erasureDetected,
        confidence: 0.55,
        fillScores: row.fillScores,
        crossOutScores: row.crossOutScores,
        bubbleCenters: row.bubbleCenters,
        hasErasure: true,
      );
    }

    if (best.value >= solidThreshold && margin >= minMargin) {
      return DetectedOmrItem(
        questionNumber: row.questionNumber,
        detectedChoice: best.key,
        status: ResponseStatus.detected,
        confidence: ((best.value - 0.12) * 1.4 + margin).clamp(0.75, 0.99),
        fillScores: row.fillScores,
        crossOutScores: row.crossOutScores,
        bubbleCenters: row.bubbleCenters,
      );
    }

    return DetectedOmrItem(
      questionNumber: row.questionNumber,
      detectedChoice: best.key,
      status: ResponseStatus.lowConfidence,
      confidence: 0.55,
      fillScores: row.fillScores,
      crossOutScores: row.crossOutScores,
      bubbleCenters: row.bubbleCenters,
    );
  }
}
