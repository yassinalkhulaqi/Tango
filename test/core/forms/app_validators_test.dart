import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/forms/app_validators.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';

void main() {
  final en = AppLocalizations(AppLocale.en);
  final ar = AppLocalizations(AppLocale.ar);

  group('AppValidators', () {
    test('required rejects blank input with the localized message', () {
      expect(AppValidators.required(en)(null), en.fieldRequired);
      expect(AppValidators.required(en)('  '), en.fieldRequired);
      expect(AppValidators.required(en)('x'), isNull);
      expect(AppValidators.required(ar)(''), ar.fieldRequired);
    });

    test('email validates shape and reports required first', () {
      final email = AppValidators.email(en);
      expect(email(''), en.fieldRequired);
      expect(email('not-an-email'), en.invalidEmail);
      expect(email('ada@example'), en.invalidEmail);
      expect(email('ada@example.com'), isNull);
      expect(email('ada.lovelace+1@code-bro.dev'), isNull);
    });

    test('password enforces the minimum length', () {
      final password = AppValidators.password(en);
      expect(password(''), en.fieldRequired);
      expect(password('short'), en.passwordTooShort);
      expect(password('long-enough'), isNull);
    });

    test('displayName enforces two trimmed characters', () {
      final name = AppValidators.displayName(en);
      expect(name(' A '), en.displayNameTooShort);
      expect(name('Ada'), isNull);
    });

    test('matches compares against the live other-field value', () {
      var current = 'secret123';
      final confirm = AppValidators.matches(en, () => current);
      expect(confirm('secret123'), isNull);
      expect(confirm('other'), en.passwordsMismatch);
      current = 'changed';
      expect(confirm('changed'), isNull);
    });

    test('compose returns the first failure', () {
      final combined = AppValidators.compose([
        AppValidators.required(en),
        AppValidators.email(en),
      ]);
      expect(combined(''), en.fieldRequired);
      expect(combined('bad'), en.invalidEmail);
      expect(combined('a@b.co'), isNull);
    });
  });
}
