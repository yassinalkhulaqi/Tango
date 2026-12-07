import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/app/shell.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/localization/app_locale.dart';

void main() {
  test('shellIndexFor maps each primary route to its tab', () {
    expect(shellIndexFor('/home'), 0);
    expect(shellIndexFor('/courses/flutter'), 1);
    expect(shellIndexFor('/playground'), 2);
    expect(shellIndexFor('/leaderboard'), 3);
    expect(shellIndexFor('/profile'), 4);
    expect(shellIndexFor('/quiz'), 0);
  });

  testWidgets('shell shows five labeled destinations', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.delegates,
        supportedLocales: AppLocale.supportedLocales,
        home: const AppShell(selectedIndex: 0, child: SizedBox.shrink()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Courses'), findsOneWidget);
  });

  testWidgets('shell mirrors destinations in Arabic RTL', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.delegates,
        supportedLocales: AppLocale.supportedLocales,
        home: const AppShell(selectedIndex: 0, child: SizedBox.shrink()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      Directionality.of(tester.element(find.byType(AppShell))),
      TextDirection.rtl,
    );
    final home = tester.getCenter(find.text('الرئيسية'));
    final profile = tester.getCenter(find.text('الملف الشخصي'));
    expect(home.dx, greaterThan(profile.dx));
  });
}
