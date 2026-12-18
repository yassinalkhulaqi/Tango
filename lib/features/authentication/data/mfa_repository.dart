import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/providers.dart';
import '../../../core/state/app_providers.dart';
import 'auth_repository.dart';

class MfaEnrollment {
  const MfaEnrollment({
    required this.secret,
    required this.otpauthUri,
    required this.recoveryCodes,
  });

  final String secret;
  final String otpauthUri;
  final List<String> recoveryCodes;

  MfaEnrollment copyWith({List<String>? recoveryCodes}) => MfaEnrollment(
    secret: secret,
    otpauthUri: otpauthUri,
    recoveryCodes: recoveryCodes ?? this.recoveryCodes,
  );
}

/// Pending challenge token issued by `/auth/login` when MFA is required.
final pendingMfaTokenProvider = StateProvider<String?>((ref) => null);

abstract interface class MfaGateway {
  Future<bool> isEnabled();
  Future<MfaEnrollment> beginEnrollment();

  /// Confirms enrollment and returns the recovery codes issued by the server.
  Future<List<String>> confirmEnrollment(String code);
  Future<void> verifyChallenge(String code);
  Future<void> verifyRecoveryCode(String code);
  Future<void> verifyStepUpCode(String code);
  Future<void> disable(String code);
  Future<List<String>> regenerateRecoveryCodes(String code);
  Future<void> stepUpWithPassword(String password);
}

Map<String, dynamic> _dataOf(Map<String, dynamic> body) {
  final raw = body['data'];
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return body;
}

List<String> _codesOf(Map<String, dynamic> body) {
  final raw = body['data'];
  if (raw is List) {
    return raw.map((value) => value.toString()).toList(growable: false);
  }
  return const <String>[];
}

class ApiMfaGateway implements MfaGateway {
  ApiMfaGateway(this._api, {required this.mfaToken, this.onAuthenticated});

  final ApiClient _api;
  final String? Function() mfaToken;
  final Future<void> Function(Map<String, dynamic> body)? onAuthenticated;

  String _requirePendingToken() {
    final token = mfaToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        code: 'mfa_token_missing',
        message: 'Sign in again to continue.',
      );
    }
    return token;
  }

  @override
  Future<bool> isEnabled() async {
    final data = _dataOf(await _api.get('/auth/mfa'));
    return data['enabled'] == true;
  }

  @override
  Future<MfaEnrollment> beginEnrollment() async {
    final data = _dataOf(await _api.post('/auth/mfa/enroll'));
    return MfaEnrollment(
      secret: data['secret']?.toString() ?? '',
      otpauthUri: data['otpauthUri']?.toString() ?? '',
      recoveryCodes: const <String>[],
    );
  }

  @override
  Future<List<String>> confirmEnrollment(String code) async {
    return _codesOf(await _api.post('/auth/mfa/confirm', data: {'code': code}));
  }

  @override
  Future<void> verifyChallenge(String code) async {
    final body = await _api.post(
      '/auth/mfa/challenge',
      data: {'mfaToken': _requirePendingToken(), 'code': code},
    );
    await onAuthenticated?.call(body);
  }

  @override
  Future<void> verifyRecoveryCode(String code) => verifyChallenge(code);

  @override
  Future<void> verifyStepUpCode(String code) async {
    await _api.post('/auth/mfa/verify', data: {'code': code});
  }

  @override
  Future<void> disable(String code) async {
    await _api.post('/auth/mfa/disable', data: {'code': code});
  }

  @override
  Future<List<String>> regenerateRecoveryCodes(String code) async {
    return _codesOf(
      await _api.post('/auth/mfa/recovery-codes', data: {'code': code}),
    );
  }

  @override
  Future<void> stepUpWithPassword(String password) async {
    await _api.post('/auth/step-up', data: {'password': password});
  }
}

final mfaGatewayProvider = Provider<MfaGateway>((ref) {
  return ApiMfaGateway(
    ref.watch(apiClientProvider),
    mfaToken: () => ref.read(pendingMfaTokenProvider),
    onAuthenticated: (body) async {
      final session = parseAuthSession(body);
      await ref
          .read(sessionProvider.notifier)
          .signIn(
            accessToken: session.accessToken!,
            refreshToken: session.refreshToken ?? '',
            userId: session.userId,
          );
      ref.read(pendingMfaTokenProvider.notifier).state = null;
    },
  );
});
