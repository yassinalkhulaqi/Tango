import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../domain/device_session.dart';

abstract interface class SecurityRepository {
  Future<List<DeviceSession>> listSessions();
  Future<void> revokeSession(String id);
  Future<void> revokeAllOtherSessions();
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}

class PreviewSecurityRepository implements SecurityRepository {
  final List<DeviceSession> _sessions = [
    const DeviceSession(
      id: 'current',
      name: 'Pixel 9 · CodeBro',
      kind: DeviceKind.phone,
      lastActive: 'now',
      current: true,
    ),
    const DeviceSession(
      id: 'laptop-1',
      name: 'MacBook Pro · Chrome',
      kind: DeviceKind.laptop,
      lastActive: '2h ago',
    ),
    const DeviceSession(
      id: 'tablet-1',
      name: 'iPad · Safari',
      kind: DeviceKind.tablet,
      lastActive: 'yesterday',
    ),
  ];

  @override
  Future<List<DeviceSession>> listSessions() async =>
      List<DeviceSession>.unmodifiable(_sessions);

  @override
  Future<void> revokeSession(String id) async {
    if (id == 'current') {
      throw const ApiException(
        code: 'session_current',
        message: 'The current session cannot be revoked.',
      );
    }
    _sessions.removeWhere((session) => session.id == id);
  }

  @override
  Future<void> revokeAllOtherSessions() async {
    _sessions.removeWhere((session) => !session.current);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (currentPassword.isEmpty) {
      throw const ApiException(
        code: 'password_required',
        message: 'The current password is required.',
      );
    }
    if (newPassword.length < 8) {
      throw const ApiException(
        code: 'password_weak',
        message: 'Use at least 8 characters.',
      );
    }
  }
}

final securityRepositoryProvider = Provider<SecurityRepository>((ref) {
  return PreviewSecurityRepository();
});
