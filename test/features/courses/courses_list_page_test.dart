import 'package:flutter/material.dart' hide Page;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/data/paged_repository.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/ui/app_states.dart';
import 'package:tango/features/courses/data/course_catalog_repository.dart';
import 'package:tango/features/courses/domain/course_model.dart';
import 'package:tango/features/courses/presentation/pages/courses_list_page.dart';
import 'package:tango/features/courses/presentation/widgets/course_card.dart';

class _FakeSource implements PagedDataSource<Course> {
  _FakeSource(this.courses, {this.delay = Duration.zero, this.fail = false});

  final List<Course> courses;
  final Duration delay;
  final bool fail;

  @override
  Future<Page<Course>> load(PageRequest request) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (fail) throw Exception('offline');
    return Page<Course>(items: courses, hasMore: false);
  }
}

const _flutter = Course(
  id: 'flutter',
  title: 'Flutter Fundamentals',
  subtitle: 'Build apps',
  category: 'Flutter',
  thumbnail: 'flutter',
  lessonCount: 10,
  progress: 3,
);
const _python = Course(
  id: 'python',
  title: 'Python 101',
  subtitle: 'Scripts',
  category: 'Python',
  thumbnail: 'python',
  lessonCount: 8,
  progress: 8,
);

Widget _app(List<Override> overrides) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.delegates,
      supportedLocales: AppLocale.supportedLocales,
      home: const CoursesListPage(),
    ),
  );
}

List<Override> _withSource(_FakeSource source) => [
  coursesPagedRepositoryProvider.overrideWithValue(
    PagedRepository<Course>(source),
  ),
];

void main() {
  testWidgets('renders the header and the course grid', (tester) async {
    await tester.pumpWidget(
      _app(_withSource(_FakeSource(const [_flutter, _python]))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Courses'), findsOneWidget);
    expect(find.byType(CourseCard), findsNWidgets(2));
    expect(find.text('Flutter Fundamentals'), findsOneWidget);
    expect(find.text('Python 101'), findsOneWidget);
  });

  testWidgets('shows skeletons while loading', (tester) async {
    await tester.pumpWidget(
      _app(
        _withSource(
          _FakeSource(const [
            _flutter,
          ], delay: const Duration(milliseconds: 100)),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CourseCardSkeleton), findsWidgets);

    await tester.pumpAndSettle();
  });

  testWidgets('search filters the grid and can be cleared', (tester) async {
    await tester.pumpWidget(
      _app(_withSource(_FakeSource(const [_flutter, _python]))),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'python');
    await tester.pump();

    expect(find.byType(CourseCard), findsOneWidget);
    expect(find.text('Python 101'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();

    expect(find.byType(CourseCard), findsNWidgets(2));
  });

  testWidgets('category and progress chips filter the grid', (tester) async {
    await tester.pumpWidget(
      _app(_withSource(_FakeSource(const [_flutter, _python]))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilterChip, 'Flutter'));
    await tester.pump();

    expect(find.byType(CourseCard), findsOneWidget);
    expect(find.text('Flutter Fundamentals'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'All').first);
    await tester.pump();
    await tester.tap(
      find.widgetWithText(FilterChip, AppLocalizations(AppLocale.en).completed),
    );
    await tester.pump();

    expect(find.byType(CourseCard), findsOneWidget);
    expect(find.text('Python 101'), findsOneWidget);
  });

  testWidgets('shows the empty state when there are no courses', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_withSource(_FakeSource(const []))));
    await tester.pumpAndSettle();

    expect(find.byType(AppEmptyView), findsOneWidget);
  });

  testWidgets('shows the error state with a retry action', (tester) async {
    await tester.pumpWidget(
      _app(_withSource(_FakeSource(const [], fail: true))),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppErrorView), findsOneWidget);
    expect(find.text(AppLocalizations(AppLocale.en).retry), findsOneWidget);

    await tester.tap(find.text(AppLocalizations(AppLocale.en).retry));
    await tester.pumpAndSettle();

    expect(find.byType(AppErrorView), findsOneWidget);
  });
}
