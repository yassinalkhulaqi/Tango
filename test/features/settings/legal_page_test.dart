import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/features/settings/presentation/pages/legal_page.dart';

Future<void> pumpPage(
  WidgetTester tester,
  Widget page, {
  Locale locale = const Locale('en'),
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 4000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar'), Locale('fr')],
      localizationsDelegates: AppLocalizations.delegates,
      home: page,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('privacy page renders every section', (tester) async {
    await pumpPage(tester, LegalPage.privacy());

    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.textContaining('Last updated'), findsOneWidget);
    for (final title in [
      'What we collect',
      'How we use it',
      'Security',
      'Retention',
      'Your rights',
      'Contact',
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
    expect(find.textContaining('No data is sold'), findsOneWidget);
  });

  testWidgets('terms page renders every section', (tester) async {
    await pumpPage(tester, LegalPage.terms());

    expect(find.text('Terms of Service'), findsOneWidget);
    for (final title in [
      'Acceptance',
      'Accounts',
      'Acceptable use',
      'Your content',
      'Availability and changes',
      'Termination',
      'Liability',
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
  });

  testWidgets('mirrors the layout for Arabic', (tester) async {
    await pumpPage(tester, LegalPage.privacy(), locale: const Locale('ar'));

    final context = tester.element(find.byType(LegalPage));
    expect(Directionality.of(context), TextDirection.rtl);
  });

  testWidgets('close button pops the page', (tester) async {
    await pumpPage(
      tester,
      Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => LegalPage.terms())),
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Terms of Service'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Terms of Service'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });
}
