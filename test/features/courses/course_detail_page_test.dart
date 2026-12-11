import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/features/courses/domain/course_model.dart';
import 'package:tango/features/courses/presentation/pages/course_detail_page.dart';
import 'package:tango/features/courses/presentation/widgets/lesson_item.dart';

Course _course({
  String category = 'Flutter',
  bool isLocked = false,
  int lessonCount = 2,
  double progress = 0,
  List<Lesson> lessons = const [],
}) {
  return Course(
    id: 'course-1',
    title: 'Flutter Mastery',
    subtitle: 'Build beautiful apps',
    category: category,
    thumbnail: '',
    lessonCount: lessonCount,
    progress: progress,
    isLocked: isLocked,
    unlockRequirement: 'Reach Level 3',
    lessons: lessons,
  );
}

const _lessons = [
  Lesson(id: 'l1', title: 'Lesson One', description: 'Start here'),
  Lesson(id: 'l2', title: 'Lesson Two', description: 'Keep going'),
];

Widget _app(Course course) {
  return ProviderScope(
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.delegates,
      supportedLocales: AppLocale.supportedLocales,
      home: CourseDetailPage(course: course),
    ),
  );
}

Future<void> _pumpWidget(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders the course header, stats, progress and lessons', (
    tester,
  ) async {
    await _pumpWidget(tester, _app(_course(progress: 1, lessons: _lessons)));

    expect(find.text('Flutter Mastery'), findsOneWidget);
    expect(find.text('Build beautiful apps'), findsOneWidget);
    expect(find.text('2 lessons'), findsNWidgets(2));
    expect(find.text('+100 XP'), findsOneWidget);
    expect(find.text('Beginner'), findsOneWidget);
    expect(find.text('Your Progress'), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('Start Learning'), findsOneWidget);
    expect(find.byType(LessonItem), findsNWidgets(2));
    expect(find.text('Lesson One'), findsOneWidget);
    expect(find.text('Lesson Two'), findsOneWidget);
  });

  testWidgets('shows the unlock requirement for locked courses', (
    tester,
  ) async {
    await _pumpWidget(tester, _app(_course(isLocked: true)));

    expect(find.text('Locked — Reach Level 3'), findsOneWidget);
    expect(find.text('Start Learning'), findsNothing);
  });

  testWidgets('falls back to generated lessons when the course is empty', (
    tester,
  ) async {
    await _pumpWidget(tester, _app(_course(lessonCount: 6)));

    expect(find.byType(LessonItem), findsNWidgets(6));
    expect(find.text('Introduction to Flutter Mastery'), findsOneWidget);

    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Start Learning'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('opens the lesson player from the start button', (tester) async {
    await _pumpWidget(tester, _app(_course(lessons: _lessons)));

    await tester.tap(find.text('Start Learning'));
    await tester.pumpAndSettle();

    expect(find.text('Mark Complete'), findsOneWidget);
    expect(find.text('Lesson One'), findsWidgets);
  });

  testWidgets('opens the lesson player from a lesson item', (tester) async {
    await _pumpWidget(tester, _app(_course(lessons: _lessons)));

    await tester.ensureVisible(find.text('Lesson Two'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lesson Two'));
    await tester.pumpAndSettle();

    expect(find.text('Mark Complete'), findsOneWidget);
    expect(find.text('Lesson Two'), findsWidgets);
  });

  testWidgets('maps each category to its icon', (tester) async {
    final cases = <String, IconData>{
      'Flutter': Icons.phone_android_rounded,
      'Python': Icons.code_rounded,
      'Security': Icons.security_rounded,
      'Web Dev': Icons.language_rounded,
      'AI / ML': Icons.psychology_rounded,
      'Unknown': Icons.menu_book_rounded,
    };

    for (final entry in cases.entries) {
      await _pumpWidget(tester, _app(_course(category: entry.key)));
      expect(
        find.byIcon(entry.value),
        findsWidgets,
        reason: 'category ${entry.key} should render ${entry.value}',
      );
    }
  });
}
