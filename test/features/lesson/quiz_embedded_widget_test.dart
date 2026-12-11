import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/features/lesson_interactive/domain/lesson_models.dart';
import 'package:tango/features/lesson_interactive/presentation/widgets/quiz_embedded_widget.dart';

const _question = LessonQuizQuestion(
  id: 'q1',
  question: 'What is 2 + 2?',
  options: ['3', '4', '5'],
  correctIndex: 1,
  explanation: 'Four is the correct answer.',
  points: 10,
);

Widget _app(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.delegates,
    supportedLocales: AppLocale.supportedLocales,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

Future<void> _pumpWidget(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
}

Widget _quiz({
  int? selectedAnswer,
  bool showResult = false,
  bool isSubmitting = false,
  ValueChanged<int>? onAnswerSelected,
  VoidCallback? onNext,
}) {
  return QuizEmbeddedWidget(
    question: _question,
    selectedAnswer: selectedAnswer,
    showResult: showResult,
    onAnswerSelected: onAnswerSelected ?? (_) {},
    onNext: onNext ?? () {},
    isSubmitting: isSubmitting,
  );
}

void main() {
  group('QuizEmbeddedWidget', () {
    testWidgets('renders the question, options and XP badge', (tester) async {
      await _pumpWidget(tester, _app(_quiz()));

      expect(find.text('Knowledge Check'), findsOneWidget);
      expect(find.text('What is 2 + 2?'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('10 XP'), findsOneWidget);
    });

    testWidgets('selecting an option reports its index', (tester) async {
      int? selected;
      await _pumpWidget(
        tester,
        _app(_quiz(onAnswerSelected: (index) => selected = index)),
      );

      await tester.tap(find.text('4'));

      expect(selected, 1);
    });

    testWidgets('ignores taps while submitting', (tester) async {
      int? selected;
      await _pumpWidget(
        tester,
        _app(
          _quiz(
            isSubmitting: true,
            onAnswerSelected: (index) => selected = index,
          ),
        ),
      );

      await tester.tap(find.text('4'));

      expect(selected, isNull);
    });

    testWidgets('shows correct feedback and advances on next', (tester) async {
      var nextCalls = 0;
      await _pumpWidget(
        tester,
        _app(
          _quiz(selectedAnswer: 1, showResult: true, onNext: () => nextCalls++),
        ),
      );

      expect(find.text('Correct!'), findsOneWidget);
      expect(find.text('Four is the correct answer.'), findsOneWidget);
      expect(find.text('Correct! Next'), findsOneWidget);

      await tester.tap(find.text('Correct! Next'));
      expect(nextCalls, 1);
    });

    testWidgets('shows incorrect feedback and retries on next', (tester) async {
      var nextCalls = 0;
      await _pumpWidget(
        tester,
        _app(
          _quiz(selectedAnswer: 0, showResult: true, onNext: () => nextCalls++),
        ),
      );

      expect(find.text('Incorrect'), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);

      await tester.tap(find.text('Try Again'));
      expect(nextCalls, 1);
    });

    testWidgets('reveals the correct option and the wrong selection', (
      tester,
    ) async {
      await _pumpWidget(
        tester,
        _app(_quiz(selectedAnswer: 0, showResult: true)),
      );

      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    });

    testWidgets('submit is disabled until an answer is selected', (
      tester,
    ) async {
      await _pumpWidget(tester, _app(_quiz()));

      final button = tester.widget<PremiumQuizButton>(
        find.byType(PremiumQuizButton),
      );
      expect(button.onPressed, isNull);

      await _pumpWidget(tester, _app(_quiz(selectedAnswer: 1)));
      final enabled = tester.widget<PremiumQuizButton>(
        find.byType(PremiumQuizButton),
      );
      expect(enabled.onPressed, isNotNull);
    });
  });

  group('QuizOptionWidget', () {
    testWidgets('calls onTap while unanswered and ignores it when revealed', (
      tester,
    ) async {
      var taps = 0;
      await _pumpWidget(
        tester,
        _app(
          QuizOptionWidget(
            text: 'Option',
            isSelected: false,
            isCorrect: false,
            isRevealed: false,
            onTap: () => taps++,
          ),
        ),
      );

      await tester.tap(find.text('Option'));
      expect(taps, 1);

      await _pumpWidget(
        tester,
        _app(
          QuizOptionWidget(
            text: 'Option',
            isSelected: true,
            isCorrect: true,
            isRevealed: true,
            onTap: () => taps++,
          ),
        ),
      );

      await tester.tap(find.text('Option'));
      expect(taps, 1);
    });
  });

  group('PremiumQuizButton', () {
    testWidgets('is disabled when there is no callback', (tester) async {
      var taps = 0;
      await _pumpWidget(
        tester,
        _app(
          PremiumQuizButton(
            text: 'Go',
            isDisabled: true,
            onPressed: () => taps++,
          ),
        ),
      );

      await tester.tap(find.text('Go'));
      expect(taps, 0);
    });

    testWidgets('invokes the callback when enabled', (tester) async {
      var taps = 0;
      await _pumpWidget(
        tester,
        _app(PremiumQuizButton(text: 'Go', onPressed: () => taps++)),
      );

      await tester.tap(find.text('Go'));
      expect(taps, 1);
    });
  });
}
