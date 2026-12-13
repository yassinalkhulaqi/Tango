import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/ui/security_tokens.dart';
import 'package:tango/features/authentication/presentation/controllers/mfa_controller.dart';

import '../../support/security_fakes.dart';

void main() {
  test('verifying a code succeeds and records the call', () async {
    final gateway = FakeMfaGateway();
    final controller = MfaController(gateway);

    final ok = await controller.submitCode('123456');

    expect(ok, isTrue);
    expect(controller.state.isSuccess, isTrue);
    expect(controller.state.attempts, 0);
    expect(gateway.calls, contains('verifyChallenge:123456'));
    controller.dispose();
  });

  test('accepts Arabic-Indic digits in a challenge', () async {
    final gateway = FakeMfaGateway();
    final controller = MfaController(gateway);

    final ok = await controller.submitCode('١٢٣٤٥٦');

    expect(ok, isTrue);
    expect(gateway.calls, contains('verifyChallenge:123456'));
    controller.dispose();
  });

  test('incomplete codes fail locally without a network call', () async {
    final gateway = FakeMfaGateway();
    final controller = MfaController(gateway);

    final ok = await controller.submitCode('123');

    expect(ok, isFalse);
    expect(controller.state.errorCode, 'invalid_format');
    expect(gateway.calls, isEmpty);
    controller.dispose();
  });

  test('server error codes are preserved for localized mapping', () async {
    final gateway = FakeMfaGateway(failCode: 'mfa_invalid');
    final controller = MfaController(gateway);

    final ok = await controller.submitCode('123456');

    expect(ok, isFalse);
    expect(controller.state.errorCode, 'mfa_invalid');
    expect(controller.state.attempts, 1);
    controller.dispose();
  });

  test('locks after the maximum number of attempts', () async {
    final gateway = FakeMfaGateway(failCode: 'mfa_invalid');
    final controller = MfaController(gateway);

    for (var i = 0; i < MfaController.maxAttempts; i++) {
      expect(await controller.submitCode('123456'), isFalse);
    }
    expect(controller.state.isLocked, isTrue);

    final blocked = await controller.submitCode('123456');
    expect(blocked, isFalse);
    expect(controller.state.errorCode, 'too_many_attempts');
    expect(
      gateway.calls.where((call) => call.startsWith('verifyChallenge')),
      hasLength(MfaController.maxAttempts),
    );
    controller.dispose();
  });

  test('recovery codes can be submitted and reset attempts', () async {
    final gateway = FakeMfaGateway(failCode: 'mfa_invalid');
    final controller = MfaController(gateway);
    await controller.submitCode('123456');
    gateway.failCode = null;
    controller.resetAttempts();

    final ok = await controller.submitRecoveryCode('111111');

    expect(ok, isTrue);
    expect(controller.state.attempts, 0);
    expect(controller.state.isSuccess, isTrue);
    controller.dispose();
  });

  test('enrollment enables two-factor authentication', () async {
    final gateway = FakeMfaGateway();
    final controller = MfaController(gateway);

    final enrollment = await controller.beginEnrollment();
    expect(enrollment, isNotNull);
    expect(controller.state.enrollment, isNotNull);

    final ok = await controller.submitCode('123456', flow: MfaFlow.enrollment);

    expect(ok, isTrue);
    expect(controller.state.enabled, isTrue);
    expect(gateway.calls, contains('confirmEnrollment:123456'));
    controller.dispose();
  });

  test('password step-up rejects empty input', () async {
    final gateway = FakeMfaGateway();
    final controller = MfaController(gateway);

    expect(await controller.stepUpWithPassword(''), isFalse);
    expect(controller.state.errorCode, 'password_required');

    expect(await controller.stepUpWithPassword(gateway.password), isTrue);
    controller.dispose();
  });

  test('disable clears enrollment and status', () async {
    final gateway = FakeMfaGateway(enabled: true);
    final controller = MfaController(gateway);
    await controller.beginEnrollment();
    await controller.submitCode('654321', flow: MfaFlow.enrollment);

    await controller.disable("123456");

    expect(controller.state.enabled, isFalse);
    expect(controller.state.enrollment, isNull);
    controller.dispose();
  });

  test('formatted codes normalize to canonical groups', () {
    expect(SecurityDigits.grouped('12-34-56'), '123-456');
  });
}
