import 'enums.dart';

class AnswerKeyItem {
  const AnswerKeyItem({
    required this.id,
    required this.examId,
    required this.questionNumber,
    required this.correctChoice,
    this.points = 1.0,
  });

  final String id;
  final String examId;
  final int questionNumber;
  final AnswerChoice correctChoice;
  final double points;

  AnswerKeyItem copyWith({
    String? id,
    String? examId,
    int? questionNumber,
    AnswerChoice? correctChoice,
    double? points,
  }) {
    return AnswerKeyItem(
      id: id ?? this.id,
      examId: examId ?? this.examId,
      questionNumber: questionNumber ?? this.questionNumber,
      correctChoice: correctChoice ?? this.correctChoice,
      points: points ?? this.points,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'exam_id': examId,
    'question_number': questionNumber,
    'correct_choice': correctChoice.label,
    'points': points,
  };

  factory AnswerKeyItem.fromMap(Map<String, Object?> map) {
    final rawChoice = map['correct_choice'] as String?;
    final parsed = AnswerChoice.tryParse(rawChoice);
    if (parsed == null) {
      throw FormatException('Invalid stored answer choice: "$rawChoice".');
    }
    return AnswerKeyItem(
      id: map['id']! as String,
      examId: map['exam_id']! as String,
      questionNumber: (map['question_number']! as num).toInt(),
      correctChoice: parsed,
      points: (map['points']! as num).toDouble(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AnswerKeyItem &&
          id == other.id &&
          examId == other.examId &&
          questionNumber == other.questionNumber &&
          correctChoice == other.correctChoice &&
          points == other.points;

  @override
  int get hashCode =>
      Object.hash(id, examId, questionNumber, correctChoice, points);

  @override
  String toString() =>
      'AnswerKeyItem(Q$questionNumber: ${correctChoice.label}, $points pts)';
}
