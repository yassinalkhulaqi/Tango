import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/network/api_exception.dart';

void main() {
  group('ApiException.localizedMessage', () {
    test('maps known codes to localized strings in every locale', () {
      const expected = {
        AppLocale.en: 'Connection timed out. Check your internet connection.',
        AppLocale.ar: 'انتهت مهلة الاتصال. تحقق من اتصالك بالإنترنت.',
      };
      for (final entry in expected.entries) {
        final l10n = AppLocalizations(entry.key);
        const error = ApiException(
          code: 'network_timeout',
          message: 'raw fallback',
        );
        expect(error.localizedMessage(l10n), entry.value);
      }
    });

    test('maps auth codes and preserves server message otherwise', () {
      final l10n = AppLocalizations(AppLocale.en);
      expect(
        const ApiException(
          code: 'INVALID_CREDENTIALS',
          message: 'raw',
        ).localizedMessage(l10n),
        'Invalid email or password.',
      );
      expect(
        const ApiException(
          code: 'SOME_SERVER_CODE',
          message: 'server text',
        ).localizedMessage(l10n),
        'server text',
      );
    });
  });
}
