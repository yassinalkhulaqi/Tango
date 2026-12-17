import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/observability/redaction.dart';

void main() {
  group('redactText', () {
    test('removes bearer tokens', () {
      expect(redactText('Bearer abc.def-123_456'), 'Bearer [REDACTED]');
      expect(
        redactText('Authorization: Bearer abc.def-123_456'),
        'Authorization: [REDACTED]',
      );
    });

    test('removes JWTs wherever they appear', () {
      const jwt =
          'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJ1c2VyLTEifQ.c2lnbmF0dXJlLXZhbHVl';
      expect(redactText('jwt $jwt failed'), 'jwt [REDACTED_JWT] failed');
    });

    test('removes sensitive key/value pairs', () {
      expect(
        redactText('{"password":"hunter2","refreshToken":"abc"}'),
        '{"password":"[REDACTED]","refreshToken":"[REDACTED]"}',
      );
      expect(
        redactText('api_key=super-secret&page=2'),
        'api_key=[REDACTED]&page=2',
      );
    });

    test('removes email addresses', () {
      expect(
        redactText('user learner@codebro.app not found'),
        'user [REDACTED_EMAIL] not found',
      );
    });

    test('keeps harmless text intact', () {
      const text = 'SocketException: Connection refused (port 5432)';
      expect(redactText(text), text);
    });
  });

  group('redactValue', () {
    test('walks maps and lists', () {
      expect(
        redactValue({
          'user': 'a@b.co',
          'nested': ['Bearer tok-1', 42],
        }),
        {
          'user': '[REDACTED_EMAIL]',
          'nested': ['Bearer [REDACTED]', 42],
        },
      );
    });
  });
}
