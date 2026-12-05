import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/localization/locale_controller.dart';
import 'package:tango/features/settings/presentation/pages/language_settings_page.dart';

Future<void> _pump(WidgetTester tester, LocaleController controller) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(controller.code),
      localizationsDelegates: AppLocalizations.delegates,
      supportedLocales: AppLocale.supportedLocales,
      home: LanguageSettingsPage(controller: controller),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders the language settings page', (tester) async {
    final controller = LocaleController();
    await _pump(tester, controller);
    expect(find.byType(LanguageSettingsPage), findsOneWidget);
    expect(
      find.text(
        AppLocalizations.of(
          tester.element(find.byType(LanguageSettingsPage)),
        ).selectLanguage,
      ),
      findsWidgets,
    );
  });

  testWidgets('shows all six languages', (tester) async {
    await _pump(tester, LocaleController());
    expect(find.byType(ChoiceChip), findsNWidgets(6));
  });

  testWidgets('changing language updates the controller', (tester) async {
    final controller = LocaleController();
    await _pump(tester, controller);
    await tester.tap(find.widgetWithText(ChoiceChip, AppLocale.fr.nativeName));
    await tester.pumpAndSettle();
    expect(controller.locale, AppLocale.fr);
  });

  testWidgets('shows RTL badge for Arabic', (tester) async {
    await _pump(tester, LocaleController(AppLocale.ar));
    expect(find.text('RTL'), findsOneWidget);
  });
}
