import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/providers.dart';
import '../domain/device_session.dart';

abstract interface class SecurityRepository {
  Future<List<DeviceSession>> listSessions();
  Future<void> revokeSession(String id);
  Future<void> revokeAllOtherSessions();
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
  Future<Map<String, dynamic>> exportData();
  Future<void> deleteAccount({required String password});
}

({String name, DeviceKind kind}) describeUserAgent(String? userAgent) {
  final ua = (userAgent ?? '').trim();
  if (ua.isEmpty) return (name: 'Unknown device', kind: DeviceKind.browser);
  final lower = ua.toLowerCase();

  final String os;
  if (lower.contains('android')) {
    os = 'Android';
  } else if (lower.contains('iphone') || lower.contains('ipad')) {
    os = lower.contains('ipad') ? 'iPad' : 'iPhone';
  } else if (lower.contains('mac os') || lower.contains('macintosh')) {
    os = 'macOS';
  } else if (lower.contains('windows')) {
    os = 'Windows';
  } else if (lower.contains('linux')) {
    os = 'Linux';
  } else if (lower.contains('ios')) {
    os = 'iOS';
  } else {
    os = 'Unknown OS';
  }

  final String client;
  if (lower.contains('okhttp') ||
      lower.contains('dart-io') ||
      lower.contains('dart')) {
    client = 'CodeBro app';
  } else if (lower.contains('edg/')) {
    client = 'Edge';
  } else if (lower.contains('chrome')) {
    client = 'Chrome';
  } else if (lower.contains('firefox')) {
    client = 'Firefox';
  } else if (lower.contains('safari')) {
    client = 'Safari';
  } else {
    client = 'Browser';
  }

  final DeviceKind kind;
  if (lower.contains('ipad') || lower.contains('tablet')) {
    kind = DeviceKind.tablet;
  } else if (lower.contains('iphone') || lower.contains('android')) {
    kind = DeviceKind.phone;
  } else if (os == 'macOS' || os == 'Windows') {
    kind = DeviceKind.laptop;
  } else {
    kind = DeviceKind.browser;
  }

  return (name: '$os · $client', kind: kind);
}

String describeLastActive(DateTime? timestamp, {DateTime? now}) {
  if (timestamp == null) return 'Unknown';
  final reference = now ?? DateTime.now();
  final diff = reference.difference(timestamp);
  if (diff.inSeconds < 60) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  final local = timestamp.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

DateTime? _parseDate(Object? value) {
  if (value is String) return DateTime.tryParse(value);
  return null;
}

class ApiSecurityRepository implements SecurityRepository {
  ApiSecurityRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<DeviceSession>> listSessions() async {
    final body = await _api.get('/auth/sessions');
    final raw = body['data'];
    final list = raw is List ? raw : const <dynamic>[];
    return list
        .whereType<Map>()
        .map((entry) {
          final session = Map<String, dynamic>.from(entry);
          final described = describeUserAgent(session['userAgent']?.toString());
          return DeviceSession(
            id: session['id']?.toString() ?? '',
            name: described.name,
            kind: described.kind,
            lastActive: describeLastActive(_parseDate(session['lastUsedAt'])),
            current: session['current'] == true,
          );
        })
        .toList(growable: false);
  }

  @override
  Future<void> revokeSession(String id) async {
    await _api.delete('/auth/sessions/$id');
  }

  @override
  Future<void> revokeAllOtherSessions() async {
    await _api.post('/auth/sessions/revoke-others');
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _api.post(
      '/auth/change-password',
      data: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
  }

  @override
  Future<Map<String, dynamic>> exportData() async {
    final body = await _api.get('/users/me/export');
    final data = body['data'];
    return data is Map ? Map<String, dynamic>.from(data) : body;
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    await _api.delete('/users/me', data: {'password': password});
  }
}

final securityRepositoryProvider = Provider<SecurityRepository>((ref) {
  return ApiSecurityRepository(ref.watch(apiClientProvider));
});
