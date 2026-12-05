import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/localization/localized_widgets.dart';
import 'package:tango/core/localization/locale_controller.dart';

Widget _wrap(Widget child, {AppLocale locale = AppLocale.en}) => MaterialApp(
  locale: Locale(locale.code),
  localizationsDelegates: AppLocalizations.delegates,
  supportedLocales: AppLocale.supportedLocales,
  home: Scaffold(body: child),
);

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  AppLocale? locale,
}) async {
  await tester.pumpWidget(_wrap(child, locale: locale ?? AppLocale.en));
  await tester.pumpAndSettle();
}

void main() {
  group('LocalizedText', () {
    testWidgets('renders the selected string', (tester) async {
      await _pump(tester, LocalizedText((l) => l.welcome));
      expect(find.text(AppLocalizations(AppLocale.en).welcome), findsOneWidget);
    });

    testWidgets('reads from the scoped locale', (tester) async {
      await _pump(
        tester,
        LocalizedText((l) => l.welcome),
        locale: AppLocale.ar,
      );
      expect(find.text(AppLocalizations(AppLocale.ar).welcome), findsOneWidget);
    });
  });

  group('LocaleChip', () {
    testWidgets('shows the native name', (tester) async {
      await _pump(tester, LocaleChip(locale: AppLocale.fr));
      expect(find.text(AppLocale.fr.nativeName), findsOneWidget);
    });

    testWidgets('calls onSelected with the locale', (tester) async {
      AppLocale? selected;
      await _pump(
        tester,
        LocaleChip(
          locale: AppLocale.ur,
          onSelected: (locale) => selected = locale,
        ),
      );
      await tester.tap(find.byType(LocaleChip));
      await tester.pumpAndSettle();
      expect(selected, AppLocale.ur);
    });
  });

  group('LocalePicker', () {
    testWidgets('groups RTL and LTR locales', (tester) async {
      await _pump(
        tester,
        LocalePicker(current: AppLocale.en, onChanged: (_) {}),
      );
      expect(
        find.text(AppLocalizations(AppLocale.en).rtlLanguages),
        findsOneWidget,
      );
      expect(
        find.text(AppLocalizations(AppLocale.en).ltrLanguages),
        findsOneWidget,
      );
      expect(find.byType(LocaleChip), findsNWidgets(6));
    });
  });

  group('LocalizationScope', () {
    testWidgets('applies RTL direction from the controller', (tester) async {
      final controller = LocaleController(AppLocale.ar);
      await tester.pumpWidget(
        MaterialApp(
          home: LocalizationScope(
            controller: controller,
            child: const DirectionalityAssertion(),
          ),
        ),
      );
      expect(find.byType(DirectionalityAssertion), findsOneWidget);
    });
  });
}

class DirectionalityAssertion extends StatelessWidget {
  const DirectionalityAssertion({super.key});

  @override
  Widget build(BuildContext context) {
    assert(Directionality.of(context) == TextDirection.rtl);
    return const SizedBox.shrink();
  }
}
