import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/ui/security_tokens.dart';

class MfaEnrollment {
  const MfaEnrollment({
    required this.secret,
    required this.otpauthUri,
    required this.recoveryCodes,
  });

  final String secret;
  final String otpauthUri;
  final List<String> recoveryCodes;
}

abstract interface class MfaGateway {
  Future<bool> isEnabled();
  Future<MfaEnrollment> beginEnrollment();
  Future<void> confirmEnrollment(String code);
  Future<void> verifyChallenge(String code);
  Future<void> verifyRecoveryCode(String code);
  Future<void> disable();
  Future<List<String>> regenerateRecoveryCodes();
  Future<void> stepUpWithPassword(String password);
}

class PreviewMfaGateway implements MfaGateway {
  static const String demoSecret = 'JBSWY3DPEHPK3PXP';
  static const List<String> demoRecoveryCodes = [
    'A1B2-C3D4-E5F6',
    'F6E5-D4C3-B2A1',
    '9Z8Y-X7W6-V5U4',
    '4U5V-W6X7-Y8Z9',
    'K1L2-M3N4-P5Q6',
    'Q5P4-N3M2-L1K0',
    'R2S3-T4U5-V6W7',
    'W7V6-U5T4-S3R2',
  ];

  bool _enabled = false;
  List<String> _codes = List<String>.from(demoRecoveryCodes);

  @override
  Future<bool> isEnabled() async => _enabled;

  @override
  Future<MfaEnrollment> beginEnrollment() async {
    _codes = List<String>.from(demoRecoveryCodes);
    return MfaEnrollment(
      secret: demoSecret,
      otpauthUri:
          'otpauth://totp/CodeBro?secret=$demoSecret&issuer=CodeBro&algorithm=SHA1&digits=6&period=30',
      recoveryCodes: List<String>.unmodifiable(_codes),
    );
  }

  @override
  Future<void> confirmEnrollment(String code) async {
    _requireSixDigits(code);
    _enabled = true;
  }

  @override
  Future<void> verifyChallenge(String code) async {
    _requireSixDigits(code);
  }

  @override
  Future<void> verifyRecoveryCode(String code) async {
    final normalized = _normalizeRecoveryCode(code);
    final index = _codes.indexWhere(
      (stored) => _normalizeRecoveryCode(stored) == normalized,
    );
    if (index < 0) {
      throw const ApiException(
        code: 'mfa_invalid',
        message: 'That recovery code is not valid.',
      );
    }
    _codes = List<String>.from(_codes)..removeAt(index);
  }

  static String _normalizeRecoveryCode(String code) =>
      code.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();

  @override
  Future<void> disable() async {
    _enabled = false;
  }

  @override
  Future<List<String>> regenerateRecoveryCodes() async {
    final shifted = _codes.isEmpty
        ? demoRecoveryCodes
        : <String>[..._codes.sublist(1), _codes.first];
    _codes = List<String>.from(shifted);
    return List<String>.unmodifiable(_codes);
  }

  @override
  Future<void> stepUpWithPassword(String password) async {
    if (password.isEmpty) {
      throw const ApiException(
        code: 'password_required',
        message: 'A password is required.',
      );
    }
  }

  void _requireSixDigits(String code) {
    if (SecurityDigits.normalize(code).length != 6) {
      throw const ApiException(
        code: 'mfa_invalid',
        message: 'Enter all six digits.',
      );
    }
  }
}

final mfaGatewayProvider = Provider<MfaGateway>((ref) {
  return PreviewMfaGateway();
});
