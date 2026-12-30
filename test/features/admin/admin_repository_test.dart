import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/features/admin/data/admin_repository.dart';

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.responder);

  final Map<String, dynamic> Function(RequestOptions options) responder;
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(responder(options)),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

({ApiAdminRepository repository, _RecordingAdapter adapter}) build(
  Map<String, dynamic> Function(RequestOptions options) responder,
) {
  final adapter = _RecordingAdapter(responder);
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
    ..httpClientAdapter = adapter;
  return (
    repository: ApiAdminRepository(
      ApiClient(baseUrl: 'https://api.test/api/v1', dio: dio),
    ),
    adapter: adapter,
  );
}

void main() {
  test('parses the reports queue', () async {
    final built = build(
      (_) => {
        'data': [
          {
            'id': 'r1',
            'targetType': 'POST',
            'targetId': 'p1',
            'reason': 'SPAM',
            'status': 'OPEN',
            'details': 'bad post',
            'reporter': {'displayName': 'Alice'},
            'createdAt': '2026-12-19T10:00:00.000Z',
          },
        ],
      },
    );

    final reports = await built.repository.reports(status: 'OPEN');

    expect(built.adapter.requests.single.path, '/social/admin/reports');
    expect(built.adapter.requests.single.queryParameters, {
      'limit': 30,
      'status': 'OPEN',
    });
    expect(reports.single.id, 'r1');
    expect(reports.single.reporterName, 'Alice');
    expect(reports.single.isOpen, isTrue);
    expect(reports.single.createdAt, isNotNull);
  });

  test('resolves and dismisses with the API status values', () async {
    final built = build(
      (_) => {
        'data': {'id': 'r1', 'status': 'RESOLVED'},
      },
    );

    await built.repository.resolveReport(
      'r1',
      dismiss: false,
      resolution: 'removed',
    );
    expect(
      built.adapter.requests.last.path,
      '/social/admin/reports/r1/resolve',
    );
    expect(built.adapter.requests.last.data, {
      'status': 'RESOLVED',
      'resolution': 'removed',
    });

    await built.repository.resolveReport('r1', dismiss: true);
    expect(built.adapter.requests.last.data, {'status': 'DISMISSED'});
  });

  test('parses users and filters by suspension state', () async {
    final built = build(
      (_) => {
        'data': [
          {
            'id': 'u1',
            'email': 'a@b.co',
            'displayName': 'Alice',
            'role': 'USER',
            'suspendedAt': '2026-12-19T00:00:00.000Z',
            'suspensionReason': 'spam',
          },
        ],
      },
    );

    final users = await built.repository.users(status: 'suspended');

    expect(built.adapter.requests.single.queryParameters, {
      'limit': 30,
      'status': 'suspended',
    });
    expect(users.single.isSuspended, isTrue);
    expect(users.single.suspensionReason, 'spam');

    await built.repository.users(status: 'all');
    expect(built.adapter.requests.last.queryParameters, {'limit': 30});
  });

  test('suspends with and without a duration and reinstates', () async {
    final built = build((_) => {'data': {}});

    await built.repository.suspendUser('u1', reason: 'abuse');
    expect(built.adapter.requests.last.path, '/admin/users/u1/suspend');
    expect(built.adapter.requests.last.data, {'reason': 'abuse'});

    await built.repository.suspendUser(
      'u1',
      reason: 'abuse',
      durationHours: 24,
    );
    expect(built.adapter.requests.last.data, {
      'reason': 'abuse',
      'durationHours': 24,
    });

    await built.repository.unsuspendUser('u1');
    expect(built.adapter.requests.last.path, '/admin/users/u1/unsuspend');
  });

  test('parses the audit trail', () async {
    final built = build(
      (_) => {
        'data': [
          {
            'id': 'a1',
            'action': 'admin.user_suspended',
            'actorId': 'admin-1',
            'targetType': 'user',
            'targetId': 'u1',
            'createdAt': '2026-12-19T00:00:00.000Z',
          },
        ],
      },
    );

    final entries = await built.repository.auditLogs();

    expect(built.adapter.requests.single.path, '/admin/audit-logs');
    expect(entries.single.action, 'admin.user_suspended');
    expect(entries.single.targetId, 'u1');
  });
}
