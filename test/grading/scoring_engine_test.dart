import 'package:flutter_test/flutter_test.dart';
import 'package:photograde/core/models/entities.dart';
import 'package:photograde/core/models/enums.dart';
import 'package:photograde/features/grading/scoring_engine.dart';
import 'package:photograde/features/scanner/omr/omr_models.dart';

void main() {
  group('ScoringEngine (A–E, weights, erasure limits, analytics)', () {
    final key = [
      const AnswerKeyItem(
        id: 'k1',
        examId: 'e1',
        questionNumber: 1,
        correctChoice: AnswerChoice.a,
        points: 1,
      ),
      const AnswerKeyItem(
        id: 'k2',
        examId: 'e1',
        questionNumber: 2,
        correctChoice: AnswerChoice.e,
        points: 2,
      ),
      const AnswerKeyItem(
        id: 'k3',
        examId: 'e1',
        questionNumber: 3,
        correctChoice: AnswerChoice.c,
        points: 1,
      ),
    ];

    test('computes weighted score, pass/fail, and manual override', () {
      final detected = [
        const DetectedOmrItem(
          questionNumber: 1,
          detectedChoice: AnswerChoice.a,
          status: ResponseStatus.detected,
          confidence: 0.95,
          fillScores: {},
          bubbleCenters: {},
        ),
        const DetectedOmrItem(
          questionNumber: 2,
          detectedChoice: AnswerChoice.d,
          status: ResponseStatus.lowConfidence,
          confidence: 0.55,
          fillScores: {},
          bubbleCenters: {},
        ),
        const DetectedOmrItem(
          questionNumber: 3,
          detectedChoice: null,
          status: ResponseStatus.blank,
          confidence: 0.8,
          fillScores: {},
          bubbleCenters: {},
        ),
      ];

      final outcome = ScoringEngine.gradeDetected(
        submissionId: 's1',
        answerKey: key,
        detectedItems: detected,
        passingPercent: 75.0,
      );

      expect(outcome.earnedPoints, 1.0);
      expect(outcome.maxPoints, 4.0);
      expect(outcome.percentage, 25.0);
      expect(outcome.passed, isFalse);
      expect(outcome.flaggedCount, 2);

      // Teacher overrides Q2 to E (2 pts) -> total 3/4 = 75% PASS
      final overridden = outcome.responses
          .map(
            (r) => r.questionNumber == 2
                ? r.copyWith(
                    finalChoice: AnswerChoice.e,
                    manuallyOverridden: true,
                  )
                : r,
          )
          .toList();

      final recalculated = ScoringEngine.recalculate(
        answerKey: key,
        responses: overridden,
        passingPercent: 75.0,
      );

      expect(recalculated.earnedPoints, 3.0);
      expect(recalculated.percentage, 75.0);
      expect(recalculated.passed, isTrue);
      expect(recalculated.flaggedCount, 1);
    });

    test('enforces strict (0), limited (N), and unlimited erasure allowance', () {
      final detected = [
        const DetectedOmrItem(
          questionNumber: 1,
          detectedChoice: AnswerChoice.a,
          status: ResponseStatus.erasureDetected,
          confidence: 0.6,
          fillScores: {},
          bubbleCenters: {},
          hasErasure: true,
        ),
        const DetectedOmrItem(
          questionNumber: 2,
          detectedChoice: AnswerChoice.e,
          status: ResponseStatus.erasureDetected,
          confidence: 0.6,
          fillScores: {},
          bubbleCenters: {},
          hasErasure: true,
        ),
        const DetectedOmrItem(
          questionNumber: 3,
          detectedChoice: AnswerChoice.c,
          status: ResponseStatus.detected,
          confidence: 0.95,
          fillScores: {},
          bubbleCenters: {},
        ),
      ];

      // Strict (0): both erased items (Q1, Q2) invalidated -> only Q3 (1 pt) scores
      final strict = ScoringEngine.gradeDetected(
        submissionId: 's1',
        answerKey: key,
        detectedItems: detected,
        passingPercent: 75.0,
        maxAllowedErasures: 0,
      );
      expect(strict.erasureCount, 2);
      expect(strict.earnedPoints, 1.0);
      expect(strict.responses[0].invalidatedByErasure, isTrue);
      expect(strict.responses[1].invalidatedByErasure, isTrue);

      // Limit = 1: Q1 allowed (1 pt), Q2 invalidated (0 pt), Q3 clean (1 pt) -> 2/4
      final allowOne = ScoringEngine.gradeDetected(
        submissionId: 's1',
        answerKey: key,
        detectedItems: detected,
        passingPercent: 75.0,
        maxAllowedErasures: 1,
      );
      expect(allowOne.earnedPoints, 2.0);
      expect(allowOne.responses[0].invalidatedByErasure, isFalse);
      expect(allowOne.responses[1].invalidatedByErasure, isTrue);

      // Unlimited (null): all 3 score -> 4/4 (100%)
      final unlimited = ScoringEngine.gradeDetected(
        submissionId: 's1',
        answerKey: key,
        detectedItems: detected,
        passingPercent: 75.0,
        maxAllowedErasures: null,
      );
      expect(unlimited.earnedPoints, 4.0);
      expect(unlimited.percentage, 100.0);
    });

    test('computes per-question A–E distribution and score buckets', () {
      final now = DateTime.now();
      final sub1 = Submission(
        id: 's1',
        examId: 'e1',
        studentNameSnapshot: 'Alice',
        scanMode: SheetMode.borderedColumns,
        earnedPoints: 4,
        maxPoints: 4,
        percentage: 100,
        passed: true,
        flaggedCount: 0,
        gradedAt: now,
        updatedAt: now,
      );
      final sub2 = Submission(
        id: 's2',
        examId: 'e1',
        studentNameSnapshot: 'Bob',
        scanMode: SheetMode.borderedColumns,
        earnedPoints: 1,
        maxPoints: 4,
        percentage: 25,
        passed: false,
        flaggedCount: 0,
        gradedAt: now,
        updatedAt: now,
      );

      final analytics = ScoringEngine.computeAnalytics(
        answerKey: key,
        choiceCount: 5,
        submissions: [
          SubmissionWithResponses(
            submission: sub1,
            responses: const [
              GradedResponse(
                id: 'r1',
                submissionId: 's1',
                questionNumber: 1,
                finalChoice: AnswerChoice.a,
                status: ResponseStatus.detected,
                confidence: 0.99,
                isCorrect: true,
                pointsEarned: 1,
              ),
              GradedResponse(
                id: 'r2',
                submissionId: 's1',
                questionNumber: 2,
                finalChoice: AnswerChoice.e,
                status: ResponseStatus.detected,
                confidence: 0.99,
                isCorrect: true,
                pointsEarned: 2,
              ),
              GradedResponse(
                id: 'r3',
                submissionId: 's1',
                questionNumber: 3,
                finalChoice: AnswerChoice.c,
                status: ResponseStatus.detected,
                confidence: 0.99,
                isCorrect: true,
                pointsEarned: 1,
              ),
            ],
          ),
          SubmissionWithResponses(
            submission: sub2,
            responses: const [
              GradedResponse(
                id: 'r4',
                submissionId: 's2',
                questionNumber: 1,
                finalChoice: AnswerChoice.a,
                status: ResponseStatus.detected,
                confidence: 0.99,
                isCorrect: true,
                pointsEarned: 1,
              ),
              GradedResponse(
                id: 'r5',
                submissionId: 's2',
                questionNumber: 2,
                finalChoice: AnswerChoice.a,
                status: ResponseStatus.detected,
                confidence: 0.99,
                isCorrect: false,
                pointsEarned: 0,
              ),
              GradedResponse(
                id: 'r6',
                submissionId: 's2',
                questionNumber: 3,
                finalChoice: null,
                status: ResponseStatus.blank,
                confidence: 0.99,
                isCorrect: false,
                pointsEarned: 0,
              ),
            ],
          ),
        ],
      );

      expect(analytics.gradedCount, 2);
      expect(analytics.averagePercent, 62.5);
      expect(analytics.passRatePercent, 50.0);
      expect(analytics.itemStats[1].choiceCounts[AnswerChoice.e], 1);
      expect(analytics.itemStats[1].choiceCounts[AnswerChoice.a], 1);
      expect(analytics.itemStats[2].blankCount, 1);
      expect(analytics.scoreDistribution.first.count, 1); // <50%
      expect(analytics.scoreDistribution.last.count, 1); // 90+
    });

    test('computeAnalytics uses current key without stale isCorrect double-counting and guards 4-choice map', () {
      final now = DateTime.now();
      final editedKey = [
        const AnswerKeyItem(
          id: 'k1',
          examId: 'e1',
          questionNumber: 1,
          correctChoice: AnswerChoice.b, // Changed from A to B
        ),
        const AnswerKeyItem(
          id: 'k2',
          examId: 'e1',
          questionNumber: 2,
          correctChoice: AnswerChoice.c,
        ),
      ];
      final sub = Submission(
        id: 's1',
        examId: 'e1',
        studentNameSnapshot: 'Alice',
        scanMode: SheetMode.borderedColumns,
        earnedPoints: 1,
        maxPoints: 2,
        percentage: 50,
        passed: false,
        flaggedCount: 0,
        gradedAt: now,
        updatedAt: now,
      );
      final analytics = ScoringEngine.computeAnalytics(
        answerKey: editedKey,
        choiceCount: 4,
        submissions: [
          SubmissionWithResponses(
            submission: sub,
            responses: const [
              GradedResponse(
                id: 'r1',
                submissionId: 's1',
                questionNumber: 1,
                finalChoice: AnswerChoice.a, // Stale isCorrect: true, disagrees with new key B
                status: ResponseStatus.detected,
                confidence: 0.99,
                isCorrect: true,
                pointsEarned: 1,
              ),
              GradedResponse(
                id: 'r2',
                submissionId: 's1',
                questionNumber: 2,
                finalChoice: AnswerChoice.e, // Out-of-range E for 4-choice exam
                status: ResponseStatus.detected,
                confidence: 0.99,
                isCorrect: false,
                pointsEarned: 0,
              ),
            ],
          ),
        ],
      );

      expect(analytics.itemStats[0].correctCount, 0);
      expect(analytics.itemStats[1].choiceCounts.containsKey(AnswerChoice.e), isFalse);
      // Equal 0% accuracy -> mostMissedItems tie-breaks deterministically by questionNumber.
      expect(analytics.mostMissedItems.map((m) => m.questionNumber), [1, 2]);
    });
  });
}
