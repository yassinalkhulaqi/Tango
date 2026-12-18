import 'package:flutter_riverpod/misc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/features/achievements/data/achievements_repository.dart';
import 'package:tango/features/profile/data/user_repository.dart';
import 'package:tango/features/profile/presentation/pages/profile_page.dart';
import 'package:tango/features/progress/data/progress_repository.dart';
import 'package:tango/features/progress/domain/progress_models.dart';

Widget _app({
  Locale locale = const Locale('en'),
  required List<Override> overrides,
}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.delegates,
      supportedLocales: AppLocale.supportedLocales,
      home: const ProfilePage(),
    ),
  );
}

const _profile = UserProfile(
  id: 'user-1',
  displayName: 'Ada Lovelace',
  xp: 1250,
  level: 4,
  streakCount: 7,
);

final _dashboard = HomeDashboardData(
  progress: const UserProgress(
    xp: 1250,
    level: 4,
    streak: 7,
    lessonsCompleted: 12,
    quizzesPassed: 5,
    rank: 42,
  ),
  streak: const StreakInfo(current: 7, longest: 12, activeToday: true),
  quests: const <DailyQuest>[],
  ledger: const <XpTransaction>[],
);

List<Override> get _overrides => [
  meProvider.overrideWith((ref) async => _profile),
  homeDashboardProvider.overrideWith((ref) async => _dashboard),
  badgesProvider.overrideWith((ref) async => const []),
];

void main() {
  testWidgets('profile renders the signed-in user and real progress', (
    tester,
  ) async {
    await tester.pumpWidget(_app(overrides: _overrides));
    await tester.pumpAndSettle();

    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.text('AL'), findsOneWidget);
    expect(find.text('1,250'), findsOneWidget);
    expect(find.text('42'), findsNothing);
    expect(find.textContaining('#42'), findsOneWidget);
  });

  testWidgets('profile mirrors in Arabic RTL', (tester) async {
    await tester.pumpWidget(
      _app(locale: const Locale('ar'), overrides: _overrides),
    );
    await tester.pumpAndSettle();

    expect(
      Directionality.of(tester.element(find.byType(ProfilePage))),
      TextDirection.rtl,
    );
    expect(find.text('Ada Lovelace'), findsOneWidget);
  });

  testWidgets('profile fits a 360x640 phone without overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(overrides: _overrides));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
