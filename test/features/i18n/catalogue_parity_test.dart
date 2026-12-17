import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/catalogues/catalogue.dart';
import 'package:tango/core/localization/catalogue_audit.dart';

void main() {
  group('translation parity', () {
    test('every locale is complete against the English source', () {
      final issues = CatalogueAudit.auditAll(
        reference: englishStrings,
        catalogues: translationCatalogues,
      );
      expect(
        issues,
        isEmpty,
        reason: issues.entries
            .map(
              (entry) =>
                  '${entry.key}: ${entry.value.map((issue) => '${issue.key}(${issue.kind})').join(', ')}',
            )
            .join('\n'),
      );
    });

    test('all six locales are registered', () {
      expect(
        translationCatalogues.keys.toSet(),
        AppLocaleHelper.codes.toSet(),
      );
    });

    test('the English source has no empty values', () {
      final empty = englishStrings.entries
          .where((entry) => entry.value.trim().isEmpty)
          .map((entry) => entry.key);
      expect(empty, isEmpty);
    });

    test('no locale ships a raw key as its value', () {
      translationCatalogues.forEach((locale, catalogue) {
        catalogue.forEach((key, value) {
          expect(value, isNot(key), reason: '$locale/$key');
        });
      });
    });

    test('placeholders are preserved in translations', () {
      final placeholder = RegExp(r'\{(\d+)\}');
      translationCatalogues.forEach((locale, catalogue) {
        for (final entry in englishStrings.entries) {
          final source = placeholder
              .allMatches(entry.value)
              .map((match) => match.group(1))
              .toSet();
          if (source.isEmpty) continue;
          final translated = catalogue[entry.key];
          if (translated == null) continue;
          final target = placeholder
              .allMatches(translated)
              .map((match) => match.group(1))
              .toSet();
          expect(
            target,
            containsAll(source),
            reason: '$locale/${entry.key} lost a placeholder',
          );
        }
      });
    });
  });
}
