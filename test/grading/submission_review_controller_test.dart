import 'package:flutter_test/flutter_test.dart';
import 'package:photograde/core/models/entities.dart';
import 'package:photograde/core/models/enums.dart';
import 'package:photograde/features/grading/application/submission_review_controller.dart';
import 'package:photograde/features/grading/domain/scan_review_queue.dart';
import 'package:photograde/features/scanner/omr/omr_models.dart';

void main() {
  final now = DateTime(2026, 12, 1, 10, 0);

  Exam makeExam({int? maxAllowedErasures = 0}) => Exam(
    id: 'exam-1',
    classId: 'class-1',
    title: 'Midterm',
    totalItems: 2,
    sheetMode: SheetMode.borderedColumns,
    omrTemplateType: OmrTemplateType.items20,
    passingPercent: 75,
    defaultPoints: 1,
    examDate: now,
    updatedAt: now,
    choiceCount: 5,
    maxAllowedErasures: maxAllowedErasures,
  );

  List<AnswerKeyItem> makeKey() => const [
    AnswerKeyItem(
      id: 'k1',
      examId: 'exam-1',
      questionNumber: 1,
      correctChoice: AnswerChoice.a,
    ),
    AnswerKeyItem(
      id: 'k2',
      examId: 'exam-1',
      questionNumber: 2,
      correctChoice: AnswerChoice.b,
    ),
  ];

  List<Student> makeStudents() => [
    Student(
      id: 's1',
      classId: 'class-1',
      studentCode: '2026-001',
      fullName: 'Alvarez, Marco',
      updatedAt: now,
    ),
    Student(
      id: 's2',
      classId: 'class-1',
      studentCode: '2026-002',
      fullName: 'Bautista, Clara',
      updatedAt: now,
    ),
  ];

  OmrScanResult makeScanResult({
    required AnswerChoice q1,
    required AnswerChoice? q2,
    ResponseStatus q2Status = ResponseStatus.detected,
    bool q2Erasure = false,
  }) => OmrScanResult(
    templateType: OmrTemplateType.items20,
    imageWidth: 800,
    imageHeight: 1100,
    fiducialCornersNormalized: const [
      Point2D(0.05, 0.05),
      Point2D(0.95, 0.05),
      Point2D(0.95, 0.95),
      Point2D(0.05, 0.95),
    ],
    items: [
      DetectedOmrItem(
        questionNumber: 1,
        detectedChoice: q1,
        status: ResponseStatus.detected,
        confidence: 0.95,
        fillScores: {q1: 0.85},
        bubbleCenters: const {},
      ),
      DetectedOmrItem(
        questionNumber: 2,
        detectedChoice: q2,
        status: q2Status,
        confidence: 0.6,
        fillScores: {?q2: 0.75},
        bubbleCenters: const {},
        hasErasure: q2Erasure,
      ),
    ],
  );

  test('sets initError when queue has no drafts', () {
    final ctrl = SubmissionReviewController();
    addTearDown(ctrl.dispose);

    ctrl.initFromQueue(
      exam: makeExam(),
      answerKey: makeKey(),
      students: makeStudents(),
      existingSubs: const [],
      queue: const ScanReviewQueue(examId: 'exam-1', drafts: []),
    );

    expect(ctrl.initialized, isFalse);
    expect(ctrl.initError, 'No scanned paper data available to review.');
  });

  test('auto-selects next ungraded student, caches outcomes, and applies overrides & erasure rules', () {
    var seq = 0;
    final ctrl = SubmissionReviewController(idGenerator: () => 'sub-${++seq}');
    addTearDown(ctrl.dispose);

    final exam = makeExam(maxAllowedErasures: 0);
    final key = makeKey();
    final students = makeStudents();
    final existing = [
      SubmissionWithResponses(
        submission: Submission(
          id: 'existing-1',
          examId: exam.id,
          studentId: 's1',
          studentNameSnapshot: 'Alvarez, Marco',
          scanMode: SheetMode.borderedColumns,
          earnedPoints: 2,
          maxPoints: 2,
          percentage: 100,
          passed: true,
          flaggedCount: 0,
          gradedAt: now,
          updatedAt: now,
        ),
        responses: const [],
      ),
    ];

    final queue = ScanReviewQueue(
      examId: exam.id,
      drafts: [
        ScannedPaperDraft(
          imagePath: '/nonexistent/paper1.jpg',
          scanMode: SheetMode.borderedColumns,
          scanResult: makeScanResult(
            q1: AnswerChoice.a,
            q2: AnswerChoice.c,
            q2Status: ResponseStatus.lowConfidence,
          ),
        ),
        ScannedPaperDraft(
          imagePath: '/nonexistent/paper2.jpg',
          scanMode: SheetMode.borderedColumns,
          scanResult: makeScanResult(q1: AnswerChoice.a, q2: AnswerChoice.b),
        ),
      ],
    );

    ctrl.initFromQueue(
      exam: exam,
      answerKey: key,
      students: students,
      existingSubs: existing,
      queue: queue,
    );

    expect(ctrl.initialized, isTrue);
    expect(ctrl.queueTotal, 2);
    expect(ctrl.queueIndex, 0);
    expect(ctrl.hasMoreInQueue, isTrue);
    expect(ctrl.selectedStudent?.id, 's2');
    expect(ctrl.assignedDisplayName, 'Bautista, Clara');
    expect(ctrl.filter, ReviewFilter.flagged);

    final firstOutcome = ctrl.outcomeFor(exam: exam, answerKey: key);
    final cachedOutcome = ctrl.outcomeFor(exam: exam, answerKey: key);
    expect(identical(firstOutcome, cachedOutcome), isTrue);
    expect(firstOutcome.earnedPoints, 1.0);
    expect(ctrl.visibleResponses(firstOutcome).map((r) => r.questionNumber), [2]);

    // Manual choice fix resolves Q2 to B (2/2, 100% PASS).
    ctrl.overrideChoice(2, AnswerChoice.b);
    final fixedOutcome = ctrl.outcomeFor(exam: exam, answerKey: key);
    expect(identical(firstOutcome, fixedOutcome), isFalse);
    expect(fixedOutcome.earnedPoints, 2.0);
    expect(fixedOutcome.passed, isTrue);

    // Strict erasure rule (0 allowed) invalidates Q2 when erasure toggled on.
    ctrl.toggleErasure(2, true);
    final erasureOutcome = ctrl.outcomeFor(exam: exam, answerKey: key);
    expect(erasureOutcome.erasureCount, 1);
    expect(erasureOutcome.earnedPoints, 1.0);
    ctrl.setFilter(ReviewFilter.erasures);
    expect(ctrl.visibleResponses(erasureOutcome).map((r) => r.questionNumber), [2]);
    ctrl.setFilter(ReviewFilter.incorrect);
    expect(ctrl.visibleResponses(erasureOutcome).map((r) => r.questionNumber), [2]);

    // Manual name clears roster selection.
    ctrl.setManualName('Santos, Ramon');
    expect(ctrl.selectedStudent, isNull);
    expect(ctrl.assignedDisplayName, 'Santos, Ramon');

    // Advance to second draft in batch queue.
    ctrl.loadDraft(
      exam: exam,
      answerKey: key,
      students: students,
      existingSubs: existing,
      index: 1,
    );
    expect(ctrl.queueIndex, 1);
    expect(ctrl.hasMoreInQueue, isFalse);
    expect(ctrl.filter, ReviewFilter.all);
    final draft2Outcome = ctrl.outcomeFor(exam: exam, answerKey: key);
    expect(draft2Outcome.earnedPoints, 2.0);
    expect(draft2Outcome.passed, isTrue);
  });
}
