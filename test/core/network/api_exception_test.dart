import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/network/api_exception.dart';

void main() {
  final l10n = AppLocalizations(AppLocale.en);

  group('ApiException.fromJson', () {
    test('reads code, message and details from the error envelope', () {
      final exception = ApiException.fromJson({
        'error': {
          'code': 'VALIDATION_ERROR',
          'message': 'Email is invalid',
          'details': {'field': 'email'},
        },
      }, statusCode: 422);

      expect(exception.code, 'VALIDATION_ERROR');
      expect(exception.message, 'Email is invalid');
      expect(exception.statusCode, 422);
      expect(exception.details, {'field': 'email'});
    });

    test('defaults missing fields inside the error envelope', () {
      final exception = ApiException.fromJson({'error': <String, dynamic>{}});

      expect(exception.code, 'unknown');
      expect(exception.message, 'Something went wrong.');
      expect(exception.statusCode, isNull);
    });

    test('falls back to a top-level message without an envelope', () {
      final exception = ApiException.fromJson({'message': 'Server exploded'});

      expect(exception.code, 'unknown');
      expect(exception.message, 'Server exploded');
    });

    test('uses defaults when the body has no message at all', () {
      final exception = ApiException.fromJson(const {});

      expect(exception.code, 'unknown');
      expect(exception.message, 'Something went wrong.');
    });
  });

  group('localizedMessage', () {
    ApiException withCode(String code) =>
        ApiException(code: code, message: 'server message');

    test('maps known codes to localized copy', () {
      expect(withCode('bad_response').localizedMessage(l10n), l10n.badResponse);
      expect(
        withCode('network_timeout').localizedMessage(l10n),
        l10n.networkTimeout,
      );
      expect(
        withCode('network_unreachable').localizedMessage(l10n),
        l10n.networkUnreachable,
      );
      expect(
        withCode('network_error').localizedMessage(l10n),
        l10n.networkUnreachable,
      );
      expect(
        withCode('INVALID_REFRESH_TOKEN').localizedMessage(l10n),
        l10n.sessionExpired,
      );
      expect(
        withCode('INVALID_CREDENTIALS').localizedMessage(l10n),
        l10n.invalidCredentials,
      );
      expect(withCode('EMAIL_IN_USE').localizedMessage(l10n), l10n.emailInUse);
      expect(
        withCode('VALIDATION_ERROR').localizedMessage(l10n),
        l10n.validationError,
      );
    });

    test('falls back to the server message for unknown codes', () {
      expect(
        withCode('SOMETHING_ELSE').localizedMessage(l10n),
        'server message',
      );
    });
  });

  test('toString includes the code and message', () {
    const exception = ApiException(code: 'X', message: 'Y');

    expect(exception.toString(), 'ApiException(X): Y');
  });
}
