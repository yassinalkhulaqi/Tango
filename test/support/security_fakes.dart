import 'package:tango/core/network/api_exception.dart';
import 'package:tango/features/authentication/data/mfa_repository.dart';
import 'package:tango/features/authentication/presentation/controllers/mfa_controller.dart';
import 'package:tango/features/settings/data/security_repository.dart';
import 'package:tango/features/settings/domain/device_session.dart';

MfaEnrollment testEnrollment() => const MfaEnrollment(
  secret: 'TESTSECRET123456',
  otpauthUri: 'otpauth://totp/CodeBro?secret=TESTSECRET123456',
  recoveryCodes: ['111111', '222222', '333333'],
);

class FakeMfaGateway implements MfaGateway {
  FakeMfaGateway({
    this.enabled = false,
    this.enrollment,
    this.failCode,
    this.password = 'correct-password',
  });

  bool enabled;
  MfaEnrollment? enrollment;
  String? failCode;
  String password;
  final List<String> calls = <String>[];

  @override
  Future<bool> isEnabled() async => enabled;

  @override
  Future<MfaEnrollment> beginEnrollment() async {
    calls.add('beginEnrollment');
    _maybeFail();
    return enrollment ?? testEnrollment();
  }

  @override
  Future<List<String>> confirmEnrollment(String code) async {
    calls.add('confirmEnrollment:$code');
    _maybeFail();
    _requireDigits(code);
    enabled = true;
    return const ['AAAA-BBBB-CCCC', 'DDDD-EEEE-FFFF'];
  }

  @override
  Future<void> verifyChallenge(String code) async {
    calls.add('verifyChallenge:$code');
    _maybeFail();
    _requireDigits(code);
  }

  @override
  Future<void> verifyRecoveryCode(String code) async {
    calls.add('verifyRecoveryCode:$code');
    _maybeFail();
    if (!testEnrollment().recoveryCodes.contains(code)) {
      throw const ApiException(code: 'mfa_invalid', message: 'Invalid code');
    }
  }

  @override
  Future<void> verifyStepUpCode(String code) async {
    calls.add('verifyStepUpCode:$code');
    _maybeFail();
    _requireDigits(code);
  }

  @override
  Future<void> disable(String code) async {
    calls.add('disable:$code');
    enabled = false;
  }

  @override
  Future<List<String>> regenerateRecoveryCodes(String code) async {
    calls.add('regenerateRecoveryCodes:$code');
    return const ['4444-4444', '5555-5555'];
  }

  @override
  Future<void> stepUpWithPassword(String value) async {
    calls.add('stepUpWithPassword');
    _maybeFail();
    if (value != password) {
      throw const ApiException(
        code: 'password_invalid',
        message: 'Invalid password',
      );
    }
  }

  void _maybeFail() {
    final code = failCode;
    if (code != null) {
      throw ApiException(code: code, message: code);
    }
  }

  void _requireDigits(String code) {
    if (code.length != 6) {
      throw const ApiException(code: 'mfa_invalid', message: 'Invalid code');
    }
  }
}

class SeededMfaController extends MfaController {
  SeededMfaController(
    super.gateway, {
    MfaEnrollment? enrollment,
    bool enabled = false,
  }) {
    state = state.copyWith(enrollment: enrollment, enabled: enabled);
  }
}

class FakeSecurityRepository implements SecurityRepository {
  FakeSecurityRepository({List<DeviceSession>? sessions})
    : _sessions = List<DeviceSession>.from(
        sessions ??
            const <DeviceSession>[
              DeviceSession(
                id: 'current',
                name: 'Phone',
                kind: DeviceKind.phone,
                lastActive: 'now',
                current: true,
              ),
              DeviceSession(
                id: 'remote',
                name: 'Laptop',
                kind: DeviceKind.laptop,
                lastActive: 'yesterday',
              ),
            ],
      );

  final List<DeviceSession> _sessions;
  final List<String> calls = <String>[];

  @override
  Future<List<DeviceSession>> listSessions() async =>
      List<DeviceSession>.unmodifiable(_sessions);

  @override
  Future<void> revokeSession(String id) async {
    calls.add('revoke:$id');
    _sessions.removeWhere((session) => session.id == id);
  }

  @override
  Future<void> revokeAllOtherSessions() async {
    calls.add('revokeAll');
    _sessions.removeWhere((session) => !session.current);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    calls.add('changePassword');
  }

  @override
  Future<Map<String, dynamic>> exportData() async {
    calls.add('exportData');
    return const {'id': 'user-1', 'email': 'dev@example.com'};
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    calls.add('deleteAccount');
  }
}
