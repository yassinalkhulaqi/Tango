import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_exception.dart';
import 'package:tango/features/authentication/data/mfa_repository.dart';

void main() {
  group('PreviewMfaGateway', () {
    test('starts disabled and enrolls with demo credentials', () async {
      final gateway = PreviewMfaGateway();

      expect(await gateway.isEnabled(), isFalse);

      final enrollment = await gateway.beginEnrollment();
      expect(enrollment.secret, PreviewMfaGateway.demoSecret);
      expect(enrollment.otpauthUri, contains('otpauth://totp/CodeBro'));
      expect(enrollment.otpauthUri, contains(PreviewMfaGateway.demoSecret));
      expect(enrollment.recoveryCodes, hasLength(8));
    });

    test('confirmEnrollment requires six digits and enables MFA', () async {
      final gateway = PreviewMfaGateway();

      expect(
        gateway.confirmEnrollment('123'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'mfa_invalid'),
        ),
      );

      await gateway.confirmEnrollment('123 456');
      expect(await gateway.isEnabled(), isTrue);

      await gateway.disable();
      expect(await gateway.isEnabled(), isFalse);
    });

    test('verifyChallenge requires six digits', () async {
      final gateway = PreviewMfaGateway();

      await gateway.verifyChallenge('123456');
      expect(gateway.verifyChallenge('12'), throwsA(isA<ApiException>()));
    });

    test('recovery codes are single use', () async {
      final gateway = PreviewMfaGateway();
      await gateway.beginEnrollment();

      await gateway.verifyRecoveryCode('A1B2-C3D4-E5F6');

      expect(
        gateway.verifyRecoveryCode('A1B2-C3D4-E5F6'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'mfa_invalid'),
        ),
      );
    });

    test('rejects unknown recovery codes', () async {
      final gateway = PreviewMfaGateway();
      await gateway.beginEnrollment();

      expect(
        gateway.verifyRecoveryCode('0000-0000-0000'),
        throwsA(isA<ApiException>()),
      );
    });

    test('regenerates a rotated list of recovery codes', () async {
      final gateway = PreviewMfaGateway();
      final enrollment = await gateway.beginEnrollment();

      final rotated = await gateway.regenerateRecoveryCodes();

      expect(rotated, hasLength(enrollment.recoveryCodes.length));
      expect(rotated.first, enrollment.recoveryCodes[1]);
      expect(rotated.last, enrollment.recoveryCodes.first);
    });

    test('step-up requires a non-empty password', () async {
      final gateway = PreviewMfaGateway();

      await gateway.stepUpWithPassword('correct-password');

      expect(
        gateway.stepUpWithPassword(''),
        throwsA(
          isA<ApiException>().having(
            (e) => e.code,
            'code',
            'password_required',
          ),
        ),
      );
    });
  });
}
