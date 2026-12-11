import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/localization/string_keys.dart';
import 'package:tango/features/courses/data/course_catalog_repository.dart';
import 'package:tango/features/home/presentation/pages/home_page.dart';
import 'package:tango/features/progress/data/progress_repository.dart';
import 'package:tango/features/progress/domain/progress_models.dart';

final _l10n = AppLocalizations(AppLocale.en);

const _dashboard = HomeDashboardData(
  progress: UserProgress(
    xp: 1250,
    level: 4,
    streak: 7,
    longestStreak: 12,
    lessonsCompleted: 12,
    quizzesPassed: 5,
    rank: 42,
  ),
  streak: StreakInfo(current: 7, longest: 12, activeToday: true),
  quests: <DailyQuest>[],
  ledger: <XpTransaction>[],
);

const _categories = [
  CourseCategory(id: 'c1', name: 'Flutter', courseCount: 4),
  CourseCategory(id: 'c2', name: 'Python', courseCount: 2),
];

Widget _app(List<Override> overrides) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.delegates,
      supportedLocales: AppLocale.supportedLocales,
      home: const HomePage(),
    ),
  );
}

List<Override> _overrides({
  HomeDashboardData dashboard = _dashboard,
  List<CourseCategory> categories = _categories,
}) => [
  homeDashboardProvider.overrideWith((ref) async => dashboard),
  courseCategoriesProvider.overrideWith((ref) async => categories),
];

Future<void> _loadFonts() async {
  final loader = FontLoader('Inter');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/Inter-$weight.ttf'));
  }
  await loader.load();
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });
  testWidgets('renders live level, XP, streak and rank', (tester) async {
    await tester.pumpWidget(_app(_overrides()));
    await _settle(tester);

    expect(find.text('LEVEL 4'), findsOneWidget);
    expect(find.text('1250 XP'), findsOneWidget);
    expect(
      find.text(_l10n.format(StringKeys.dayStreakCount, [7])),
      findsOneWidget,
    );
    expect(
      find.text(_l10n.format(StringKeys.rankNumber, [42])),
      findsOneWidget,
    );
  });

  testWidgets('renders the stats row from live progress', (tester) async {
    await tester.pumpWidget(_app(_overrides()));
    await _settle(tester);

    expect(find.text('1,250'), findsOneWidget);
    expect(find.text(_l10n.lessons), findsOneWidget);
    expect(find.text(_l10n.dayStreak), findsOneWidget);
    expect(find.text(_l10n.totalXp), findsOneWidget);
    expect(find.text(_l10n.quizzes), findsOneWidget);
  });

  testWidgets('renders category cards from the API', (tester) async {
    await tester.pumpWidget(_app(_overrides()));
    await _settle(tester);

    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('Python'), findsOneWidget);
    expect(find.text('4 ${_l10n.courses}'), findsOneWidget);
  });

  testWidgets('hides the category row when there are no categories', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_overrides(categories: const [])));
    await _settle(tester);

    expect(find.text('Flutter'), findsNothing);
  });

  testWidgets('shows a retry header when the dashboard fails', (tester) async {
    await tester.pumpWidget(
      _app([
        homeDashboardProvider.overrideWith(
          (ref) async => throw StateError('offline'),
        ),
        courseCategoriesProvider.overrideWith((ref) async => const []),
      ]),
    );
    await _settle(tester);

    expect(find.text(_l10n.errorMessage), findsOneWidget);
    expect(find.text(_l10n.retry), findsOneWidget);
  });
}
