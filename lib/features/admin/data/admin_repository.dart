import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/providers.dart';
import '../domain/admin_models.dart';

abstract interface class AdminRepository {
  Future<List<AdminReport>> reports({String? status});
  Future<void> resolveReport(
    String id, {
    required bool dismiss,
    String? resolution,
  });
  Future<List<AdminUserRow>> users({String? status});
  Future<void> suspendUser(
    String id, {
    required String reason,
    int? durationHours,
  });
  Future<void> unsuspendUser(String id);
  Future<List<AdminAuditEntry>> auditLogs({int limit = 20});
}

List<Map<String, dynamic>> _rowsOf(Map<String, dynamic> body) {
  final raw = body['data'];
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map((row) => Map<String, dynamic>.from(row))
      .toList();
}

class ApiAdminRepository implements AdminRepository {
  ApiAdminRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<AdminReport>> reports({String? status}) async {
    final body = await _api.get(
      '/social/admin/reports',
      queryParameters: {'limit': 30, 'status': ?status},
    );
    return _rowsOf(body).map(AdminReport.fromJson).toList(growable: false);
  }

  @override
  Future<void> resolveReport(
    String id, {
    required bool dismiss,
    String? resolution,
  }) async {
    await _api.post(
      '/social/admin/reports/$id/resolve',
      data: {
        'status': dismiss ? 'DISMISSED' : 'RESOLVED',
        if (resolution != null && resolution.isNotEmpty)
          'resolution': resolution,
      },
    );
  }

  @override
  Future<List<AdminUserRow>> users({String? status}) async {
    final body = await _api.get(
      '/admin/users',
      queryParameters: {
        'limit': 30,
        'status': ?(status == 'all' ? null : status),
      },
    );
    return _rowsOf(body).map(AdminUserRow.fromJson).toList(growable: false);
  }

  @override
  Future<void> suspendUser(
    String id, {
    required String reason,
    int? durationHours,
  }) async {
    await _api.post(
      '/admin/users/$id/suspend',
      data: {'reason': reason, 'durationHours': ?durationHours},
    );
  }

  @override
  Future<void> unsuspendUser(String id) async {
    await _api.post('/admin/users/$id/unsuspend');
  }

  @override
  Future<List<AdminAuditEntry>> auditLogs({int limit = 20}) async {
    final body = await _api.get(
      '/admin/audit-logs',
      queryParameters: {'limit': limit},
    );
    return _rowsOf(body).map(AdminAuditEntry.fromJson).toList(growable: false);
  }
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return ApiAdminRepository(ref.watch(apiClientProvider));
});
