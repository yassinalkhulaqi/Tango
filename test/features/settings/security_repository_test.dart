import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_exception.dart';
import 'package:tango/features/settings/data/security_repository.dart';

void main() {
  group('PreviewSecurityRepository', () {
    test('lists sessions with the current one marked', () async {
      final repository = PreviewSecurityRepository();

      final sessions = await repository.listSessions();

      expect(sessions, hasLength(3));
      expect(sessions.where((s) => s.current), hasLength(1));
    });

    test('refuses to revoke the current session', () async {
      final repository = PreviewSecurityRepository();

      expect(
        repository.revokeSession('current'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'session_current'),
        ),
      );
    });

    test('revokes a specific session', () async {
      final repository = PreviewSecurityRepository();

      await repository.revokeSession('laptop-1');

      final sessions = await repository.listSessions();
      expect(sessions.map((s) => s.id), isNot(contains('laptop-1')));
      expect(sessions, hasLength(2));
    });

    test('revokes every other session but keeps the current one', () async {
      final repository = PreviewSecurityRepository();

      await repository.revokeAllOtherSessions();

      final sessions = await repository.listSessions();
      expect(sessions, hasLength(1));
      expect(sessions.single.current, isTrue);
    });

    test('changePassword validates the current password', () async {
      final repository = PreviewSecurityRepository();

      expect(
        repository.changePassword(currentPassword: '', newPassword: '12345678'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.code,
            'code',
            'password_required',
          ),
        ),
      );
    });

    test('changePassword enforces a minimum length', () async {
      final repository = PreviewSecurityRepository();

      expect(
        repository.changePassword(currentPassword: 'old', newPassword: 'short'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'password_weak'),
        ),
      );
    });

    test('changePassword accepts valid input', () async {
      final repository = PreviewSecurityRepository();

      await repository.changePassword(
        currentPassword: 'old-password',
        newPassword: 'long-enough-password',
      );
    });
  });
}
