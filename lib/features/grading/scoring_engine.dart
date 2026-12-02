import 'package:uuid/uuid.dart';

import '../../core/models/entities.dart';
import '../../core/models/enums.dart';
import '../../core/utils/score_format.dart';
import '../scanner/omr/omr_models.dart';

const _uuid = Uuid();

class GradingOutcome {
  const GradingOutcome({
    required this.earnedPoints,
    required this.maxPoints,
    required this.percentage,
    required this.passed,
    required this.flaggedCount,
    required this.erasureCount,
    required this.responses,
  });

  final double earnedPoints;
  final double maxPoints;
  final double percentage;
  final bool passed;
  final int flaggedCount;
  final int erasureCount;
  final List<GradedResponse> responses;
}

class ItemAnalysisStat {
  const ItemAnalysisStat({
    required this.questionNumber,
    required this.correctChoice,
    required this.points,
    required this.correctCount,
    required this.totalSubmissions,
    required this.choiceCounts,
    required this.blankCount,
  });

  final int questionNumber;
  final AnswerChoice correctChoice;
  final double points;
  final int correctCount;
  final int totalSubmissions;
  final Map<AnswerChoice, int> choiceCounts;
  final int blankCount;

  double get correctPercent =>
      totalSubmissions == 0 ? 0.0 : (correctCount / totalSubmissions) * 100.0;
}

class ScoreBucket {
  const ScoreBucket({required this.label, required this.count});

  final String label;
  final int count;
}

class ExamAnalytics {
  const ExamAnalytics({
    required this.gradedCount,
    required this.averagePercent,
    required this.passRatePercent,
    required this.highestPercent,
    required this.lowestPercent,
    required this.itemStats,
    required this.scoreDistribution,
  });

  final int gradedCount;
  final double averagePercent;
  final double passRatePercent;
  final double highestPercent;
  final double lowestPercent;
  final List<ItemAnalysisStat> itemStats;
  final List<ScoreBucket> scoreDistribution;

  List<ItemAnalysisStat> get mostMissedItems {
    final copy = [...itemStats];
    copy.sort((a, b) {
      final cmp = a.correctPercent.compareTo(b.correctPercent);
      return cmp != 0 ? cmp : a.questionNumber.compareTo(b.questionNumber);
    });
    return copy;
  }
}

class ScoringEngine {
  static GradingOutcome gradeDetected({
    required String submissionId,
    required List<AnswerKeyItem> answerKey,
    required List<DetectedOmrItem> detectedItems,
    required double passingPercent,
    int? maxAllowedErasures = 0,
  }) {
    final detectedByQ = <int, DetectedOmrItem>{
      for (final d in detectedItems) d.questionNumber: d,
    };

    final responses = <GradedResponse>[];
    for (final key in answerKey) {
      final detected = detectedByQ[key.questionNumber];
      final status = detected?.status ?? ResponseStatus.blank;
      final detectedChoice = detected?.detectedChoice;
      final hasErasure =
          (detected?.hasErasure ?? false) ||
          status == ResponseStatus.erasureDetected ||
          status == ResponseStatus.multiple;

      final finalChoice =
          status == ResponseStatus.detected ||
              status == ResponseStatus.lowConfidence ||
              status == ResponseStatus.erasureDetected
          ? detectedChoice
          : null;

      responses.add(
        GradedResponse(
          id: _uuid.v4(),
          submissionId: submissionId,
          questionNumber: key.questionNumber,
          detectedChoice: detectedChoice,
          finalChoice: finalChoice,
          status: status,
          confidence: detected?.confidence ?? 0.0,
          isCorrect: false,
          pointsEarned: 0.0,
          manuallyOverridden: false,
          hasErasure: hasErasure,
          invalidatedByErasure: false,
        ),
      );
    }

    return recalculate(
      answerKey: answerKey,
      responses: responses,
      passingPercent: passingPercent,
      maxAllowedErasures: maxAllowedErasures,
    );
  }

  static GradingOutcome recalculate({
    required List<AnswerKeyItem> answerKey,
    required List<GradedResponse> responses,
    required double passingPercent,
    int? maxAllowedErasures = 0,
  }) {
    final keyByQ = <int, AnswerKeyItem>{
      for (final k in answerKey) k.questionNumber: k,
    };

    final ordered = [...responses]
      ..sort((a, b) => a.questionNumber.compareTo(b.questionNumber));

    var earned = 0.0;
    var maxPoints = 0.0;
    var flagged = 0;
    var erasureIndex = 0;
    final updated = <GradedResponse>[];

    for (final key in answerKey) {
      maxPoints += key.points;
    }

    for (final resp in ordered) {
      final key = keyByQ[resp.questionNumber];
      final itemPoints = key?.points ?? 1.0;

      var invalidated = false;
      if (resp.hasErasure) {
        erasureIndex++;
        if (maxAllowedErasures != null && erasureIndex > maxAllowedErasures) {
          invalidated = true;
        }
      }

      final isCorrect =
          !invalidated && key != null && resp.finalChoice == key.correctChoice;
      final pts = isCorrect ? itemPoints : 0.0;
      earned += pts;

      if (resp.status.needsReview && !resp.manuallyOverridden) {
        flagged++;
      }

      updated.add(
        resp.copyWith(
          isCorrect: isCorrect,
          pointsEarned: pts,
          invalidatedByErasure: invalidated,
        ),
      );
    }

    final pct = maxPoints <= 0 ? 0.0 : (earned / maxPoints) * 100.0;
    final roundedPct = roundTo(pct, 2);
    return GradingOutcome(
      earnedPoints: earned,
      maxPoints: maxPoints,
      percentage: roundedPct,
      passed: roundedPct >= passingPercent,
      flaggedCount: flagged,
      erasureCount: erasureIndex,
      responses: updated,
    );
  }

  static ExamAnalytics computeAnalytics({
    required List<AnswerKeyItem> answerKey,
    required List<SubmissionWithResponses> submissions,
    int choiceCount = 5,
  }) {
    final activeChoices = AnswerChoice.forCount(choiceCount);
    final count = submissions.length;
    if (count == 0) {
      return ExamAnalytics(
        gradedCount: 0,
        averagePercent: 0,
        passRatePercent: 0,
        highestPercent: 0,
        lowestPercent: 0,
        scoreDistribution: _emptyBuckets(),
        itemStats: answerKey
            .map(
              (k) => ItemAnalysisStat(
                questionNumber: k.questionNumber,
                correctChoice: k.correctChoice,
                points: k.points,
                correctCount: 0,
                totalSubmissions: 0,
                choiceCounts: {for (final c in activeChoices) c: 0},
                blankCount: 0,
              ),
            )
            .toList(),
      );
    }

    var sumPct = 0.0;
    var passCount = 0;
    var high = submissions.first.submission.percentage;
    var low = submissions.first.submission.percentage;
    final bucketCounts = List<int>.filled(6, 0);

    final responseMaps = <Map<int, GradedResponse>>[];
    for (final item in submissions) {
      final sub = item.submission;
      sumPct += sub.percentage;
      if (sub.passed) passCount++;
      if (sub.percentage > high) high = sub.percentage;
      if (sub.percentage < low) low = sub.percentage;

      if (sub.percentage < 50) {
        bucketCounts[0]++;
      } else if (sub.percentage < 60) {
        bucketCounts[1]++;
      } else if (sub.percentage < 70) {
        bucketCounts[2]++;
      } else if (sub.percentage < 80) {
        bucketCounts[3]++;
      } else if (sub.percentage < 90) {
        bucketCounts[4]++;
      } else {
        bucketCounts[5]++;
      }

      responseMaps.add({
        for (final r in item.responses) r.questionNumber: r,
      });
    }

    final itemStats = <ItemAnalysisStat>[];
    for (final key in answerKey) {
      var correctCount = 0;
      var blankCount = 0;
      final counts = <AnswerChoice, int>{
        for (final c in activeChoices) c: 0,
      };
      for (final map in responseMaps) {
        final r = map[key.questionNumber];
        final choice = r?.finalChoice;
        if (choice == null) {
          blankCount++;
        } else {
          if (counts.containsKey(choice)) {
            counts[choice] = counts[choice]! + 1;
          }
          if (!(r?.invalidatedByErasure ?? false) &&
              choice == key.correctChoice) {
            correctCount++;
          }
        }
      }
      itemStats.add(
        ItemAnalysisStat(
          questionNumber: key.questionNumber,
          correctChoice: key.correctChoice,
          points: key.points,
          correctCount: correctCount,
          totalSubmissions: count,
          choiceCounts: counts,
          blankCount: blankCount,
        ),
      );
    }

    const labels = ['<50%', '50–59', '60–69', '70–79', '80–89', '90+'];
    final buckets = [
      for (var i = 0; i < labels.length; i++)
        ScoreBucket(label: labels[i], count: bucketCounts[i]),
    ];

    return ExamAnalytics(
      gradedCount: count,
      averagePercent: roundTo(sumPct / count, 1),
      passRatePercent: roundTo((passCount / count) * 100, 1),
      highestPercent: high,
      lowestPercent: low,
      itemStats: itemStats,
      scoreDistribution: buckets,
    );
  }

  static List<ScoreBucket> _emptyBuckets() => const [
    ScoreBucket(label: '<50%', count: 0),
    ScoreBucket(label: '50–59', count: 0),
    ScoreBucket(label: '60–69', count: 0),
    ScoreBucket(label: '70–79', count: 0),
    ScoreBucket(label: '80–89', count: 0),
    ScoreBucket(label: '90+', count: 0),
  ];
}
