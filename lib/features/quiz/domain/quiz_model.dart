/// A selectable answer option. [id] is the server's stable option id; [label]
/// is the localized display text.
class QuizOption {
  final String id;
  final String label;

  const QuizOption({required this.id, required this.label});
}

class QuizQuestion {
  final String id;
  final String question;

  /// Option labels in display order.
  final List<String> options;

  /// Server option ids parallel to [options]. Empty for locally-authored
  /// quizzes that have no server identity.
  final List<String> optionIds;

  /// Index of the correct option for locally-authored/offline quizzes.
  /// Server quizzes never send the answer key before grading, so this is -1
  /// and correctness must come from the submitted attempt result.
  final int correctIndex;

  /// Explanation for local quizzes. Server quizzes reveal explanations only
  /// in the graded attempt result.
  final String explanation;

  const QuizQuestion({
    required this.id,
    required this.question,
    required this.options,
    this.optionIds = const <String>[],
    this.correctIndex = -1,
    this.explanation = '',
  });

  /// Whether this question carries a client-side answer key (local quiz).
  bool get hasLocalAnswerKey => correctIndex >= 0;

  /// Server option id for the option at [index], or null when unavailable.
  String? optionIdAt(int index) {
    if (index < 0 || index >= optionIds.length) return null;
    return optionIds[index];
  }
}

/// One answer in a submission: the selected server option for a question.
class QuizAnswer {
  final String questionId;
  final String optionId;

  const QuizAnswer({required this.questionId, required this.optionId});

  Map<String, dynamic> toJson() => {
    'questionId': questionId,
    'optionId': optionId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuizAnswer &&
          other.questionId == questionId &&
          other.optionId == optionId;

  @override
  int get hashCode => Object.hash(questionId, optionId);
}

/// Server-authoritative grading for a single question, returned after submit.
class QuestionReview {
  final String questionId;
  final String? selectedOptionId;
  final String? correctOptionId;
  final bool isCorrect;
  final String? explanation;

  /// Option labels/ids as returned by the server, in display order.
  final List<QuizOption> options;

  const QuestionReview({
    required this.questionId,
    required this.selectedOptionId,
    required this.correctOptionId,
    required this.isCorrect,
    required this.explanation,
    required this.options,
  });

  factory QuestionReview.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'];
    final options = <QuizOption>[];
    if (rawOptions is List) {
      for (final item in rawOptions) {
        if (item is! Map) continue;
        final row = Map<String, dynamic>.from(item);
        options.add(
          QuizOption(
            id: '${row['id'] ?? ''}',
            label: '${row['label'] ?? row['text'] ?? ''}',
          ),
        );
      }
    }
    return QuestionReview(
      questionId: '${json['questionId'] ?? ''}',
      selectedOptionId: json['selectedOptionId'] as String?,
      correctOptionId: json['correctOptionId'] as String?,
      isCorrect: json['isCorrect'] == true,
      explanation: json['explanation'] as String?,
      options: options,
    );
  }
}

class QuizSession {
  final String courseId;
  final List<QuizQuestion> questions;
  final List<int?> answers; // null = unanswered

  const QuizSession({
    required this.courseId,
    required this.questions,
    this.answers = const [],
  });

  int get answeredCount => answers.where((a) => a != null).length;
  int get correctCount {
    int correct = 0;
    for (int i = 0; i < questions.length; i++) {
      if (answers[i] != null && answers[i] == questions[i].correctIndex) {
        correct++;
      }
    }
    return correct;
  }

  double get scorePercent =>
      questions.isEmpty ? 0 : correctCount / questions.length;
}
