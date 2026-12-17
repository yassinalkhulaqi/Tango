import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/providers.dart';

class EmailVerificationStatus {
  const EmailVerificationStatus({required this.email, required this.verified});

  final String email;
  final bool verified;
}

class EmailVerificationRequest {
  const EmailVerificationRequest({
    required this.alreadyVerified,
    this.devToken,
  });

  final bool alreadyVerified;

  /// Present only when the server runs with
  /// `EMAIL_VERIFICATION_RETURN_TOKEN=true` (local development): no email
  /// provider is bundled, so the token is handed back to the client.
  final String? devToken;
}

abstract interface class EmailVerificationRepository {
  Future<EmailVerificationStatus> status();
  Future<EmailVerificationRequest> request();
  Future<void> verify(String token);
}

Map<String, dynamic> _dataOf(Map<String, dynamic> body) {
  final raw = body['data'];
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return body;
}

class ApiEmailVerificationRepository implements EmailVerificationRepository {
  ApiEmailVerificationRepository(this._api);

  final ApiClient _api;

  @override
  Future<EmailVerificationStatus> status() async {
    final data = _dataOf(await _api.get('/auth/email/status'));
    return EmailVerificationStatus(
      email: data['email']?.toString() ?? '',
      verified: data['verified'] == true,
    );
  }

  @override
  Future<EmailVerificationRequest> request() async {
    final data = _dataOf(await _api.post('/auth/email/verification/request'));
    final token = data['verificationToken']?.toString();
    return EmailVerificationRequest(
      alreadyVerified: data['alreadyVerified'] == true,
      devToken: token == null || token.isEmpty ? null : token,
    );
  }

  @override
  Future<void> verify(String token) async {
    await _api.post('/auth/email/verify', data: {'token': token});
  }
}

final emailVerificationRepositoryProvider =
    Provider<EmailVerificationRepository>((ref) {
      return ApiEmailVerificationRepository(ref.watch(apiClientProvider));
    });
