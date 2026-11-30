import 'package:flutter_test/flutter_test.dart';

import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/locale_format.dart';

void main() {
  group('LocaleFormat.relativeTime', () {
    test('renders positive durations as future in English', () {
      expect(
        LocaleFormat.relativeTime(const Duration(days: 3), AppLocale.en),
        'in 3 days',
      );
    });

    test('renders negative durations as past in English', () {
      expect(
        LocaleFormat.relativeTime(const Duration(hours: -2), AppLocale.en),
        '2 hours ago',
      );
    });

    test('uses localized units for French and Arabic', () {
      expect(
        LocaleFormat.relativeTime(const Duration(minutes: 5), AppLocale.fr),
        contains('minute'),
      );
      expect(
        LocaleFormat.relativeTime(const Duration(minutes: 5), AppLocale.ar),
        contains('دقيقة'),
      );
    });

    test('handles every supported locale without raw fallbacks', () {
      for (final locale in AppLocale.values) {
        final text = LocaleFormat.relativeTime(
          const Duration(seconds: 30),
          locale,
        );
        expect(text, isNot(contains('null')));
        expect(text.trim().isNotEmpty, isTrue);
      }
    });
  });

  group('LocaleFormat.pluralCount', () {
    test('uses Arabic six-form rule', () {
      expect(
        LocaleFormat.pluralCount(0, AppLocale.ar, 'كتاب', 'كتب'),
        'لا كتب',
      );
      expect(
        LocaleFormat.pluralCount(2, AppLocale.ar, 'كتاب', 'كتب'),
        'كتاب (اثنان)',
      );
    });

    test('uses singular/plural in other locales', () {
      expect(
        LocaleFormat.pluralCount(1, AppLocale.en, 'lesson', 'lessons'),
        '1 lesson',
      );
      expect(
        LocaleFormat.pluralCount(3, AppLocale.tr, 'ders', 'dersler'),
        '3 dersler',
      );
    });
  });

  test('initials take the first letter of up to two words', () {
    expect(LocaleFormat.initials('  Ada  Lovelace '), 'AL');
    expect(LocaleFormat.initials('CodeBro'), 'C');
  });
}
