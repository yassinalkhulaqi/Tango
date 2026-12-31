import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/features/quiz/data/quiz_dto.dart';
import 'package:tango/features/quiz/domain/quiz_model.dart';
import 'package:tango/features/quiz/presentation/pages/quiz_page.dart';

const _questions = [
  QuizQuestion(
    id: 'q1',
    question: 'Question one?',
    options: ['a', 'b', 'c'],
    optionIds: ['q1-a', 'q1-b', 'q1-c'],
  ),
  QuizQuestion(
    id: 'q2',
    question: 'Question two?',
    options: ['x', 'y'],
    optionIds: ['q2-x', 'q2-y'],
  ),
];

/// Server answer key: q1 -> b (index 1), q2 -> x (index 0).
const _key = {'q1': 'q1-b', 'q2': 'q2-x'};

QuizAttemptResult _grade(List<QuizAnswer> answers) {
  final reviews = <QuestionReview>[];
  var correct = 0;
  for (final question in _questions) {
    String? selected;
    for (final answer in answers) {
      if (answer.questionId == question.id) {
        selected = answer.optionId;
        break;
      }
    }
    final correctId = _key[question.id]!;
    final isCorrect = selected == correctId;
    if (isCorrect) correct++;
    reviews.add(
      QuestionReview(
        questionId: question.id,
        selectedOptionId: selected,
        correctOptionId: correctId,
        isCorrect: isCorrect,
        explanation: isCorrect ? null : 'Because $correctId is the answer.',
        options: question.options
            .asMap()
            .entries
            .map(
              (e) => QuizOption(id: question.optionIds[e.key], label: e.value),
            )
            .toList(),
      ),
    );
  }
  final score = (correct / _questions.length * 100).round();
  return QuizAttemptResult(
    attemptId: 'att-1',
    score: score,
    correctAnswers: correct,
    totalQuestions: _questions.length,
    passed: score >= 70,
    xpAwarded: score >= 70 ? 50 : 0,
    reviews: reviews,
  );
}

Widget _app(Widget home) {
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.delegates,
    supportedLocales: AppLocale.supportedLocales,
    home: home,
  );
}

Future<void> _pump(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
}

Widget _host({
  Future<QuizAttemptResult?> Function(List<QuizAnswer>)? onSubmit,
}) {
  return _app(
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    QuizPage(questions: _questions, onSubmit: onSubmit),
              ),
            ),
            child: const Text('start'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('QuizPage', () {
    testWidgets('starts on the first question with next disabled', (
      tester,
    ) async {
      await _pump(tester, _app(const QuizPage(questions: _questions)));

      expect(find.text('Question one?'), findsOneWidget);
      expect(find.text('Question 1 / 2'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('Quiz'), findsOneWidget);

      final button = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Next'),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('selecting an answer enables next and advances', (
      tester,
    ) async {
      await _pump(tester, _app(const QuizPage(questions: _questions)));

      await tester.tap(find.text('b'));
      await tester.pump();

      final button = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Next'),
      );
      expect(button.onPressed, isNotNull);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Question two?'), findsOneWidget);
      expect(find.text('Question 2 / 2'), findsOneWidget);
      expect(find.text('Finish Quiz'), findsOneWidget);
    });

    testWidgets('finishing submits option ids and renders server grading', (
      tester,
    ) async {
      List<QuizAnswer>? submitted;
      await _pump(
        tester,
        _host(
          onSubmit: (answers) async {
            submitted = answers;
            return _grade(answers);
          },
        ),
      );
      await tester.tap(find.text('start'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('b'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('y'));
      await tester.pump();
      await tester.tap(find.text('Finish Quiz'));
      await tester.pumpAndSettle();

      expect(submitted, [
        const QuizAnswer(questionId: 'q1', optionId: 'q1-b'),
        const QuizAnswer(questionId: 'q2', optionId: 'q2-y'),
      ]);
      expect(find.text('Quiz Complete'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);
      // Only the wrong question (q2 -> y, correct x) is reviewed.
      expect(find.text('Review Mistakes'), findsOneWidget);
      expect(find.textContaining('Because q2-x'), findsOneWidget);
      expect(
        find.textContaining('Correct answer: x', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('Your answer: y', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('a perfect run shows full score and no mistakes section', (
      tester,
    ) async {
      await _pump(tester, _host(onSubmit: (answers) async => _grade(answers)));
      await tester.tap(find.text('start'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('b'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('x'));
      await tester.pump();
      await tester.tap(find.text('Finish Quiz'));
      await tester.pumpAndSettle();

      expect(find.text('100%'), findsOneWidget);
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.text('XP Earned: +50'), findsOneWidget);
      expect(find.text('Review Mistakes'), findsNothing);
    });

    testWidgets('a failed submission stays and shows an error, then retries', (
      tester,
    ) async {
      var calls = 0;
      await _pump(
        tester,
        _host(
          onSubmit: (answers) async {
            calls += 1;
            return calls == 1 ? null : _grade(answers);
          },
        ),
      );
      await tester.tap(find.text('start'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('b'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('x'));
      await tester.pump();
      await tester.tap(find.text('Finish Quiz'));
      await tester.pumpAndSettle();

      // Still on the quiz, with the persistent inline failure message.
      expect(find.text('Question two?'), findsOneWidget);
      expect(find.textContaining("couldn't submit"), findsOneWidget);

      await tester.tap(find.text('Finish Quiz'));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('Quiz Complete'), findsOneWidget);
    });

    testWidgets('back to courses returns to the first route', (tester) async {
      await _pump(tester, _host(onSubmit: (answers) async => _grade(answers)));
      await tester.tap(find.text('start'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('b'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('x'));
      await tester.pump();
      await tester.tap(find.text('Finish Quiz'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Back to Courses'));
      await tester.pumpAndSettle();

      expect(find.text('start'), findsOneWidget);
    });
  });

  group('QuizResultPage', () {
    testWidgets('renders server score and review explanations', (tester) async {
      final result = _grade(const [
        QuizAnswer(questionId: 'q1', optionId: 'q1-a'),
        QuizAnswer(questionId: 'q2', optionId: 'q2-y'),
      ]);
      await _pump(
        tester,
        _app(
          QuizResultPage(
            questions: _questions,
            selected: const [0, 1],
            result: result,
          ),
        ),
      );

      expect(find.text('0%'), findsOneWidget);
      expect(find.text('0 / 2'), findsOneWidget);
      expect(find.text('Review Mistakes'), findsOneWidget);
      expect(find.textContaining('Because q1-b'), findsOneWidget);
    });
  });
}
