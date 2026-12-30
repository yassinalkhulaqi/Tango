import 'package:flutter_test/flutter_test.dart';
import 'package:tango/features/quiz/data/quiz_dto.dart';
import 'package:tango/features/quiz/domain/quiz_model.dart';

void main() {
  test('parses a server quiz with object options and no answer key', () {
    final quiz = QuizDto.fromJson({
      'id': 'quiz-flutter',
      'title': 'Flutter Basics',
      'questions': [
        {
          'id': 'q1',
          'prompt': 'Which language?',
          'order': 1,
          'options': [
            {'id': 'a1', 'label': 'Kotlin', 'order': 1},
            {'id': 'a2', 'label': 'Dart', 'order': 2},
          ],
        },
      ],
    });

    expect(quiz.id, 'quiz-flutter');
    expect(quiz.questions.single.question, 'Which language?');
    expect(quiz.questions.single.options, ['Kotlin', 'Dart']);
    expect(quiz.questions.single.optionIds, ['a1', 'a2']);
    // The answer key is never sent before grading.
    expect(quiz.questions.single.correctIndex, -1);
    expect(quiz.questions.single.explanation, '');
  });

  test('tolerates legacy string options and an inline explanation', () {
    final quiz = QuizDto.fromJson({
      'id': 'dart-basics',
      'title': 'Dart Basics',
      'questions': [
        {
          'id': 'q1',
          'question': 'What is a widget?',
          'options': ['UI block', 'Database', 'Package'],
          'correctIndex': 0,
          'explanation': 'Widgets describe UI.',
        },
      ],
    });

    expect(quiz.questions.single.options, hasLength(3));
    expect(quiz.questions.single.explanation, 'Widgets describe UI.');
    expect(quiz.questions.single.correctIndex, 0);
  });

  test('parses a graded attempt with per-question reviews', () {
    final result = QuizAttemptResult.fromJson({
      'data': {
        'attemptId': 'a1',
        'score': 80,
        'correctAnswers': 4,
        'totalQuestions': 5,
        'passed': true,
        'xpAwarded': 50,
        'results': [
          {
            'questionId': 'q1',
            'selectedOptionId': 'a2',
            'correctOptionId': 'a2',
            'isCorrect': true,
            'explanation': 'Dart is the language.',
            'options': [
              {'id': 'a1', 'label': 'Kotlin', 'isCorrect': false},
              {'id': 'a2', 'label': 'Dart', 'isCorrect': true},
            ],
          },
        ],
      },
    });

    expect(result.attemptId, 'a1');
    expect(result.score, 80);
    expect(result.scorePercent, closeTo(0.8, 0.001));
    expect(result.correctAnswers, 4);
    expect(result.xpAwarded, 50);
    expect(result.passed, isTrue);
    expect(result.reviews, hasLength(1));
    expect(result.reviews.single.isCorrect, isTrue);
    expect(result.reviews.single.explanation, 'Dart is the language.');
    expect(
      result.reviews.single.options.singleWhere((o) => o.id == 'a2').label,
      'Dart',
    );
  });

  test('accepts the legacy scorePercent/correctCount shape', () {
    final result = QuizAttemptResult.fromJson({
      'scorePercent': 0.5,
      'correctCount': 1,
      'totalQuestions': 2,
      'xpAwarded': 0,
    });

    expect(result.score, 50);
    expect(result.correctAnswers, 1);
    expect(result.passed, isFalse);
  });

  test('QuizAnswer serializes to the API contract', () {
    const answer = QuizAnswer(questionId: 'q1', optionId: 'a2');
    expect(answer.toJson(), {'questionId': 'q1', 'optionId': 'a2'});
  });
}
