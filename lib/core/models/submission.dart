import 'db_codec.dart';
import 'enums.dart';

class Submission {
  const Submission({
    required this.id,
    required this.examId,
    this.studentId,
    required this.studentNameSnapshot,
    required this.scanMode,
    this.imagePath,
    required this.earnedPoints,
    required this.maxPoints,
    required this.percentage,
    required this.passed,
    required this.flaggedCount,
    this.erasureCount = 0,
    required this.gradedAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.localOnly,
  });

  final String id;
  final String examId;
  final String? studentId;
  final String studentNameSnapshot;
  final SheetMode scanMode;
  final String? imagePath;
  final double earnedPoints;
  final double maxPoints;
  final double percentage;
  final bool passed;
  final int flaggedCount;
  final int erasureCount;
  final DateTime gradedAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  Submission copyWith({
    String? id,
    String? examId,
    String? studentId,
    bool clearStudentId = false,
    String? studentNameSnapshot,
    SheetMode? scanMode,
    String? imagePath,
    bool clearImagePath = false,
    double? earnedPoints,
    double? maxPoints,
    double? percentage,
    bool? passed,
    int? flaggedCount,
    int? erasureCount,
    DateTime? gradedAt,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return Submission(
      id: id ?? this.id,
      examId: examId ?? this.examId,
      studentId: clearStudentId ? null : (studentId ?? this.studentId),
      studentNameSnapshot: studentNameSnapshot ?? this.studentNameSnapshot,
      scanMode: scanMode ?? this.scanMode,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      earnedPoints: earnedPoints ?? this.earnedPoints,
      maxPoints: maxPoints ?? this.maxPoints,
      percentage: percentage ?? this.percentage,
      passed: passed ?? this.passed,
      flaggedCount: flaggedCount ?? this.flaggedCount,
      erasureCount: erasureCount ?? this.erasureCount,
      gradedAt: gradedAt ?? this.gradedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'exam_id': examId,
    'student_id': studentId,
    'student_name_snapshot': studentNameSnapshot,
    'scan_mode': scanMode.dbValue,
    'image_path': imagePath,
    'earned_points': earnedPoints,
    'max_points': maxPoints,
    'percentage': percentage,
    'passed': DbCodec.encodeBool(passed),
    'flagged_count': flaggedCount,
    'erasure_count': erasureCount,
    'graded_at': DbCodec.encodeUtc(gradedAt),
    'updated_at': DbCodec.encodeUtc(updatedAt),
    'sync_status': syncStatus.dbValue,
  };

  factory Submission.fromMap(Map<String, Object?> map) => Submission(
    id: map['id']! as String,
    examId: map['exam_id']! as String,
    studentId: map['student_id'] as String?,
    studentNameSnapshot: (map['student_name_snapshot'] as String?) ?? 'Unnamed',
    scanMode: SheetMode.fromDb(map['scan_mode'] as String?),
    imagePath: map['image_path'] as String?,
    earnedPoints: (map['earned_points']! as num).toDouble(),
    maxPoints: (map['max_points']! as num).toDouble(),
    percentage: (map['percentage']! as num).toDouble(),
    passed: DbCodec.decodeBool(map['passed']),
    flaggedCount: (map['flagged_count']! as num).toInt(),
    erasureCount: (map['erasure_count'] as num?)?.toInt() ?? 0,
    gradedAt: DbCodec.decodeLocal(map['graded_at']),
    updatedAt: DbCodec.decodeLocal(map['updated_at']),
    syncStatus: SyncStatus.fromDb(map['sync_status'] as String?),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Submission &&
          id == other.id &&
          examId == other.examId &&
          studentId == other.studentId &&
          studentNameSnapshot == other.studentNameSnapshot &&
          scanMode == other.scanMode &&
          imagePath == other.imagePath &&
          earnedPoints == other.earnedPoints &&
          maxPoints == other.maxPoints &&
          percentage == other.percentage &&
          passed == other.passed &&
          flaggedCount == other.flaggedCount &&
          erasureCount == other.erasureCount &&
          gradedAt == other.gradedAt &&
          updatedAt == other.updatedAt &&
          syncStatus == other.syncStatus;

  @override
  int get hashCode => Object.hash(
    id,
    examId,
    studentId,
    studentNameSnapshot,
    scanMode,
    imagePath,
    earnedPoints,
    maxPoints,
    percentage,
    passed,
    flaggedCount,
    erasureCount,
    gradedAt,
    updatedAt,
    syncStatus,
  );

  @override
  String toString() => 'Submission($id, $studentNameSnapshot, $percentage%)';
}

class GradedResponse {
  const GradedResponse({
    required this.id,
    required this.submissionId,
    required this.questionNumber,
    this.detectedChoice,
    this.finalChoice,
    required this.status,
    required this.confidence,
    required this.isCorrect,
    required this.pointsEarned,
    this.manuallyOverridden = false,
    this.hasErasure = false,
    this.invalidatedByErasure = false,
  });

  final String id;
  final String submissionId;
  final int questionNumber;
  final AnswerChoice? detectedChoice;
  final AnswerChoice? finalChoice;
  final ResponseStatus status;
  final double confidence;
  final bool isCorrect;
  final double pointsEarned;
  final bool manuallyOverridden;
  final bool hasErasure;
  final bool invalidatedByErasure;

  GradedResponse copyWith({
    String? id,
    String? submissionId,
    int? questionNumber,
    AnswerChoice? detectedChoice,
    bool clearDetectedChoice = false,
    AnswerChoice? finalChoice,
    bool clearFinalChoice = false,
    ResponseStatus? status,
    double? confidence,
    bool? isCorrect,
    double? pointsEarned,
    bool? manuallyOverridden,
    bool? hasErasure,
    bool? invalidatedByErasure,
  }) {
    return GradedResponse(
      id: id ?? this.id,
      submissionId: submissionId ?? this.submissionId,
      questionNumber: questionNumber ?? this.questionNumber,
      detectedChoice: clearDetectedChoice
          ? null
          : (detectedChoice ?? this.detectedChoice),
      finalChoice: clearFinalChoice ? null : (finalChoice ?? this.finalChoice),
      status: status ?? this.status,
      confidence: confidence ?? this.confidence,
      isCorrect: isCorrect ?? this.isCorrect,
      pointsEarned: pointsEarned ?? this.pointsEarned,
      manuallyOverridden: manuallyOverridden ?? this.manuallyOverridden,
      hasErasure: hasErasure ?? this.hasErasure,
      invalidatedByErasure: invalidatedByErasure ?? this.invalidatedByErasure,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'submission_id': submissionId,
    'question_number': questionNumber,
    'detected_choice': detectedChoice?.label,
    'final_choice': finalChoice?.label,
    'status': status.dbValue,
    'confidence': confidence,
    'is_correct': DbCodec.encodeBool(isCorrect),
    'points_earned': pointsEarned,
    'manually_overridden': DbCodec.encodeBool(manuallyOverridden),
    'has_erasure': DbCodec.encodeBool(hasErasure),
    'invalidated_by_erasure': DbCodec.encodeBool(invalidatedByErasure),
  };

  factory GradedResponse.fromMap(Map<String, Object?> map) => GradedResponse(
    id: map['id']! as String,
    submissionId: map['submission_id']! as String,
    questionNumber: (map['question_number']! as num).toInt(),
    detectedChoice: AnswerChoice.tryParse(map['detected_choice'] as String?),
    finalChoice: AnswerChoice.tryParse(map['final_choice'] as String?),
    status: ResponseStatus.fromDb(map['status'] as String?),
    confidence: (map['confidence'] as num?)?.toDouble() ?? 1.0,
    isCorrect: DbCodec.decodeBool(map['is_correct']),
    pointsEarned: (map['points_earned']! as num).toDouble(),
    manuallyOverridden: DbCodec.decodeBool(map['manually_overridden']),
    hasErasure: DbCodec.decodeBool(map['has_erasure']),
    invalidatedByErasure: DbCodec.decodeBool(map['invalidated_by_erasure']),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GradedResponse &&
          id == other.id &&
          submissionId == other.submissionId &&
          questionNumber == other.questionNumber &&
          detectedChoice == other.detectedChoice &&
          finalChoice == other.finalChoice &&
          status == other.status &&
          confidence == other.confidence &&
          isCorrect == other.isCorrect &&
          pointsEarned == other.pointsEarned &&
          manuallyOverridden == other.manuallyOverridden &&
          hasErasure == other.hasErasure &&
          invalidatedByErasure == other.invalidatedByErasure;

  @override
  int get hashCode => Object.hash(
    id,
    submissionId,
    questionNumber,
    detectedChoice,
    finalChoice,
    status,
    confidence,
    isCorrect,
    pointsEarned,
    manuallyOverridden,
    hasErasure,
    invalidatedByErasure,
  );

  @override
  String toString() =>
      'GradedResponse(Q$questionNumber: ${finalChoice?.label ?? "-"}, ${status.dbValue})';
}
