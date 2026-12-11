import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/features/quiz/domain/quiz_model.dart';
import 'package:tango/features/quiz/presentation/pages/quiz_page.dart';

const _questions = [
  QuizQuestion(
    id: 'q1',
    question: 'Question one?',
    options: ['a', 'b', 'c'],
    correctIndex: 1,
    explanation: 'b is correct',
  ),
  QuizQuestion(
    id: 'q2',
    question: 'Question two?',
    options: ['x', 'y'],
    correctIndex: 0,
    explanation: 'x is correct',
  ),
];

Widget _app(Widget home) {
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.delegates,
    supportedLocales: AppLocale.supportedLocales,
    home: home,
  );
}

Future<void> _pumpWidget(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
}

/// Hosts the quiz behind a push so result-page navigation can be verified.
Widget _host({Future<void> Function(List<int?>)? onFinished}) {
  return _app(
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    QuizPage(questions: _questions, onFinished: onFinished),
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
      await _pumpWidget(tester, _app(const QuizPage(questions: _questions)));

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
      await _pumpWidget(tester, _app(const QuizPage(questions: _questions)));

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

    testWidgets('finishing reports answers and shows the result page', (
      tester,
    ) async {
      List<int?>? submitted;
      await _pumpWidget(
        tester,
        _host(
          onFinished: (answers) async {
            submitted = answers;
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

      expect(submitted, [1, 1]);
      expect(find.text('Quiz Complete'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('1 / 2 correct'), findsOneWidget);
      expect(find.text('XP Earned: +10'), findsOneWidget);
      expect(find.text('Review Mistakes'), findsOneWidget);
      expect(find.text('Correct: x'), findsOneWidget);
      expect(find.text('Correct: b'), findsNothing);
    });

    testWidgets('a perfect run hides the mistakes review', (tester) async {
      await _pumpWidget(tester, _host());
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
      expect(find.text('2 / 2 correct'), findsOneWidget);
      expect(find.text('XP Earned: +20'), findsOneWidget);
      expect(find.text('Review Mistakes'), findsNothing);
    });

    testWidgets('back to courses returns to the first route', (tester) async {
      await _pumpWidget(tester, _host());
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
    testWidgets('renders a standalone result with no answers', (tester) async {
      await _pumpWidget(
        tester,
        _app(const QuizResultPage(questions: _questions, answers: [0, 1])),
      );

      expect(find.text('0%'), findsOneWidget);
      expect(find.text('0 / 2 correct'), findsOneWidget);
      expect(find.text('Review Mistakes'), findsOneWidget);
      expect(find.text('Correct: b'), findsOneWidget);
      expect(find.text('Correct: x'), findsOneWidget);
    });
  });
}
