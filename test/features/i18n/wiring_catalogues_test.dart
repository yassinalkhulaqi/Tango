import 'package:flutter_test/flutter_test.dart';

import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/localization/catalogues/catalogue.dart';
import 'package:tango/core/localization/catalogues/wiring_keys.dart';
import 'package:tango/core/localization/string_keys.dart';

void main() {
  group('wired catalogue completeness', () {
    test('all six locales contain every source key', () {
      for (final code in AppLocaleHelper.codes) {
        final catalogue = translationCatalogues[code];
        expect(catalogue, isNotNull, reason: code);
        for (final key in StringKeys.allKeys) {
          expect(catalogue!.containsKey(key), isTrue, reason: '$code/$key');
          expect(
            catalogue[key]!.trim().isNotEmpty,
            isTrue,
            reason: '$code/$key is empty',
          );
        }
      }
    });

    test('new wiring keys exist in every catalogue', () {
      for (final entry in wiringCatalogues.entries) {
        for (final key in entry.value.keys) {
          expect(
            translationCatalogues[entry.key]!.containsKey(key),
            isTrue,
            reason: '${entry.key}/$key',
          );
        }
      }
    });

    test('resolved localizations never return a raw key', () {
      for (final code in AppLocaleHelper.codes) {
        final l10n = AppLocalizations(AppLocale.fromCode(code));
        expect(l10n.searchCourses, isNot(StringKeys.searchCourses));
        expect(l10n.loadingCourses, isNot(StringKeys.loadingCourses));
        expect(l10n.noCourses, isNot(StringKeys.noCourses));
        expect(l10n.changesSummary, isNot(StringKeys.changesSummary));
        expect(l10n.welcomeDescription, isNot(StringKeys.welcomeDescription));
      }
    });
  });
}
