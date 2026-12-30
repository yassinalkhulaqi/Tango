import '../domain/quiz_model.dart';

class QuizDto {
  const QuizDto({
    required this.id,
    required this.title,
    required this.questions,
  });

  final String id;
  final String title;
  final List<QuizQuestion> questions;

  factory QuizDto.fromJson(Map<String, dynamic> json) {
    final raw = json['questions'] ?? json['items'] ?? json['data'];
    final questions = <QuizQuestion>[];
    if (raw is List) {
      for (var i = 0; i < raw.length; i++) {
        final item = raw[i];
        if (item is! Map) continue;
        final row = Map<String, dynamic>.from(item);

        // The API sends options as {id,label,order}; older/local fixtures may
        // send plain strings or {text}. Support all three.
        final rawOptions = row['options'] ?? row['choices'];
        final labels = <String>[];
        final ids = <String>[];
        if (rawOptions is List) {
          for (var j = 0; j < rawOptions.length; j++) {
            final option = rawOptions[j];
            if (option is Map) {
              final optionRow = Map<String, dynamic>.from(option);
              labels.add('${optionRow['label'] ?? optionRow['text'] ?? ''}');
              ids.add('${optionRow['id'] ?? 'opt-$j'}');
            } else {
              labels.add('$option');
              ids.add('opt-$j');
            }
          }
        }

        questions.add(
          QuizQuestion(
            id: '${row['id'] ?? 'q$i'}',
            question: '${row['prompt'] ?? row['question'] ?? ''}',
            options: labels,
            optionIds: ids,
            // The server never sends the answer key pre-submit; default to -1.
            correctIndex: (row['correctIndex'] as num?)?.toInt() ?? -1,
            explanation: '${row['explanation'] ?? ''}',
          ),
        );
      }
    }
    return QuizDto(
      id: '${json['id'] ?? json['slug'] ?? ''}',
      title: '${json['title'] ?? 'Quiz'}',
      questions: questions,
    );
  }
}

class QuizAttemptResult {
  const QuizAttemptResult({
    required this.attemptId,
    required this.score,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.passed,
    required this.xpAwarded,
    required this.reviews,
  });

  final String attemptId;

  /// Server score as a 0-100 integer.
  final int score;
  final int correctAnswers;
  final int totalQuestions;
  final bool passed;
  final int xpAwarded;
  final List<QuestionReview> reviews;

  /// Fraction correct, 0..1 (kept for progress indicators).
  double get scorePercent => totalQuestions == 0 ? 0 : score / 100;

  factory QuizAttemptResult.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;

    // Accept both the real contract (score/correctAnswers) and the older
    // client-side shape (scorePercent/correctCount) for tolerance.
    final score =
        (data['score'] as num?)?.toInt() ??
        (((data['scorePercent'] as num?)?.toDouble() ?? 0) * 100).round();
    final correct =
        (data['correctAnswers'] as num?)?.toInt() ??
        (data['correctCount'] as num?)?.toInt() ??
        0;
    final total = (data['totalQuestions'] as num?)?.toInt() ?? 0;

    final rawResults = data['results'] ?? data['reviews'];
    final reviews = <QuestionReview>[];
    if (rawResults is List) {
      for (final item in rawResults) {
        if (item is Map) {
          reviews.add(QuestionReview.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    return QuizAttemptResult(
      attemptId: '${data['attemptId'] ?? data['id'] ?? ''}',
      score: score,
      correctAnswers: correct,
      totalQuestions: total,
      passed: data['passed'] == true || score >= 70,
      xpAwarded: (data['xpAwarded'] as num?)?.toInt() ?? 0,
      reviews: reviews,
    );
  }
}
