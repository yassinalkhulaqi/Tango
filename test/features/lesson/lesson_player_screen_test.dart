import 'package:flutter_riverpod/misc.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/features/lesson_interactive/data/lesson_repository.dart';
import 'package:tango/features/lesson_interactive/domain/lesson_models.dart';
import 'package:tango/features/lesson_interactive/presentation/screens/lesson_player_screen.dart';
import 'package:tango/features/progress/data/progress_repository.dart';

const _lessonId = 'lesson-1';

/// Records completion calls without touching the network.
class FakeProgressRepository extends ProgressRepository {
  FakeProgressRepository() : super(ApiClient(baseUrl: 'http://localhost'));

  final List<String> completedLessonIds = [];
  bool shouldFail = false;

  @override
  Future<bool> completeLesson(String lessonId) async {
    if (shouldFail) throw StateError('network down');
    completedLessonIds.add(lessonId);
    return true;
  }
}

LessonSection _section(String id, SectionType type, {String code = ''}) {
  return LessonSection(
    id: id,
    title: 'Section $id',
    content: 'Content for $id',
    codeExample: code,
    explanation: 'Explanation for $id',
    type: type,
    order: 1,
  );
}

LessonQuizQuestion _question(String id, int correctIndex) {
  return LessonQuizQuestion(
    id: id,
    question: 'Question $id?',
    options: const ['Wrong', 'Right'],
    correctIndex: correctIndex,
    explanation: 'Explanation for $id',
    points: 10,
  );
}

Lesson _lesson() {
  return Lesson(
    id: _lessonId,
    title: 'Widgets 101',
    description: 'Learn widgets',
    category: 'Flutter',
    level: 2,
    xpReward: 50,
    estimatedMinutes: 15,
    sections: [
      _section('theory', SectionType.theory),
      _section('quiz', SectionType.quiz),
      _section('summary', SectionType.summary),
    ],
    quizQuestions: [_question('q1', 1), _question('q2', 1)],
  );
}

Widget _app(List<Override> overrides, {ProgressRepository? progress}) {
  return ProviderScope(
    overrides: [
      progressRepositoryProvider.overrideWithValue(
        progress ?? FakeProgressRepository(),
      ),
      ...overrides,
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.delegates,
      supportedLocales: AppLocale.supportedLocales,
      home: const LessonPlayerScreen(lessonId: _lessonId),
    ),
  );
}

Override _lessonOverride(Future<Lesson?> Function() load) {
  return lessonFutureProvider(_lessonId).overrideWith((ref) => load());
}

Future<void> _pumpWidget(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
}

void main() {
  testWidgets('shows a loading state until the lesson resolves', (
    tester,
  ) async {
    final completer = Completer<Lesson?>();
    await _pumpWidget(tester, _app([_lessonOverride(() => completer.future)]));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(_lesson());
    await tester.pumpAndSettle();

    expect(find.text('Widgets 101'), findsOneWidget);
    expect(find.textContaining('Flutter'), findsOneWidget);
  });

  testWidgets('renders the first section and its explanation', (tester) async {
    await _pumpWidget(tester, _app([_lessonOverride(() async => _lesson())]));
    await tester.pumpAndSettle();

    expect(find.text('Section theory'), findsOneWidget);
    expect(find.text('Content for theory'), findsWidgets);
    expect(find.text('Explanation for theory'), findsWidgets);
    expect(find.text('Next Section'), findsOneWidget);
    expect(find.text('Previous'), findsNothing);
  });

  testWidgets('shows the error state when the lesson is missing', (
    tester,
  ) async {
    await _pumpWidget(tester, _app([_lessonOverride(() async => null)]));
    await tester.pumpAndSettle();

    expect(
      find.text("We couldn't complete that request. Please try again."),
      findsOneWidget,
    );
    expect(find.text('Try Again'), findsOneWidget);
  });

  testWidgets('shows the error state when loading throws', (tester) async {
    await _pumpWidget(
      tester,
      _app([_lessonOverride(() async => throw StateError('boom'))]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Try Again'), findsOneWidget);
  });

  testWidgets('retry reloads the lesson after a failure', (tester) async {
    var calls = 0;
    await _pumpWidget(
      tester,
      _app([
        _lessonOverride(() async {
          calls++;
          if (calls == 1) throw StateError('boom');
          return _lesson();
        }),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Try Again'), findsOneWidget);

    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();

    expect(find.text('Widgets 101'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('navigates forward and backward between sections', (
    tester,
  ) async {
    await _pumpWidget(tester, _app([_lessonOverride(() async => _lesson())]));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Next Section'));
    await tester.pumpAndSettle();

    expect(find.text('Knowledge Check'), findsOneWidget);
    expect(find.text('Question q1?'), findsOneWidget);
    expect(find.text('Previous'), findsOneWidget);

    await tester.tap(find.text('Previous'));
    await tester.pumpAndSettle();

    expect(find.text('Section theory'), findsOneWidget);
  });

  testWidgets('answers quiz questions and completes the lesson', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final progress = FakeProgressRepository();
    await _pumpWidget(
      tester,
      _app([_lessonOverride(() async => _lesson())], progress: progress),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Next Section'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Right'));
    await tester.pumpAndSettle();
    expect(find.text('Correct!'), findsOneWidget);

    await tester.tap(find.text('Correct! Next'));
    await tester.pumpAndSettle();
    expect(find.text('Question q2?'), findsOneWidget);

    await tester.tap(find.text('Right'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Next Section'));
    await tester.pumpAndSettle();

    expect(find.text('Lesson Complete!'), findsOneWidget);
    expect(find.text('Complete Lesson · XP Earned'), findsOneWidget);

    await tester.tap(find.text('Complete Lesson · XP Earned'));
    // Let the async completion call resolve and the overlay appear.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('+50 XP'), findsNWidgets(2));
    expect(progress.completedLessonIds, [_lessonId]);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('+50 XP'), findsOneWidget);
  });

  testWidgets('marks a wrong quiz answer and lets the user try again', (
    tester,
  ) async {
    await _pumpWidget(tester, _app([_lessonOverride(() async => _lesson())]));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Next Section'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Wrong'));
    await tester.pumpAndSettle();

    expect(find.text('Incorrect'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);
  });
}
