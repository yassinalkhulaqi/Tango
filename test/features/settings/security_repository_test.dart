import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/features/settings/data/security_repository.dart';
import 'package:tango/features/settings/domain/device_session.dart';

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

({ApiSecurityRepository repository, _RecordingAdapter adapter}) buildRepository(
  Map<String, dynamic> Function(RequestOptions options) responder,
) {
  final adapter = _RecordingAdapter(responder);
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
    ..httpClientAdapter = adapter;
  final api = ApiClient(baseUrl: 'https://api.test/api/v1', dio: dio);
  return (repository: ApiSecurityRepository(api), adapter: adapter);
}

void main() {
  group('describeUserAgent', () {
    test('recognizes browsers and operating systems', () {
      expect(
        describeUserAgent(
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/120.0',
        ),
        (name: 'Linux · Chrome', kind: DeviceKind.browser),
      );
      expect(describeUserAgent('okhttp/4.12.0 Android'), (
        name: 'Android · CodeBro app',
        kind: DeviceKind.phone,
      ));
      expect(
        describeUserAgent('Mozilla/5.0 (iPad; CPU OS 16_0) Safari/604.1'),
        (name: 'iPad · Safari', kind: DeviceKind.tablet),
      );
      expect(
        describeUserAgent(
          'Mozilla/5.0 (Macintosh; Intel Mac OS X 13_0) Firefox/120',
        ),
        (name: 'macOS · Firefox', kind: DeviceKind.laptop),
      );
    });

    test('falls back for missing agents', () {
      expect(describeUserAgent(null), (
        name: 'Unknown device',
        kind: DeviceKind.browser,
      ));
      expect(describeUserAgent(''), (
        name: 'Unknown device',
        kind: DeviceKind.browser,
      ));
    });
  });

  group('describeLastActive', () {
    final now = DateTime.utc(2026, 12, 13, 12);

    test('formats relative windows', () {
      expect(
        describeLastActive(now.subtract(const Duration(seconds: 5)), now: now),
        'now',
      );
      expect(
        describeLastActive(now.subtract(const Duration(minutes: 5)), now: now),
        '5m ago',
      );
      expect(
        describeLastActive(now.subtract(const Duration(hours: 2)), now: now),
        '2h ago',
      );
      expect(
        describeLastActive(now.subtract(const Duration(days: 3)), now: now),
        '3d ago',
      );
    });

    test('formats old timestamps as a date and missing ones explicitly', () {
      expect(
        describeLastActive(DateTime.utc(2026, 1, 5), now: now),
        contains('2026-01-05'),
      );
      expect(describeLastActive(null, now: now), 'Unknown');
    });
  });

  group('ApiSecurityRepository', () {
    test('parses the session list from the API', () async {
      final (:repository, :adapter) = buildRepository(
        (_) => {
          'data': [
            {
              'id': 's1',
              'userAgent': 'okhttp/4.12.0 Android',
              'lastUsedAt': DateTime.now().toUtc().toIso8601String(),
              'current': true,
            },
            {'id': 's2', 'userAgent': null, 'current': false},
          ],
        },
      );

      final sessions = await repository.listSessions();

      expect(adapter.requests.single.path, '/auth/sessions');
      expect(sessions, hasLength(2));
      expect(sessions.first.id, 's1');
      expect(sessions.first.name, 'Android · CodeBro app');
      expect(sessions.first.kind, DeviceKind.phone);
      expect(sessions.first.current, isTrue);
      expect(sessions.first.lastActive, 'now');
      expect(sessions.last.name, 'Unknown device');
    });

    test('revokes one session or all the others', () async {
      final (:repository, :adapter) = buildRepository((_) => {'data': {}});

      await repository.revokeSession('s2');
      await repository.revokeAllOtherSessions();

      expect(adapter.requests[0].method, 'DELETE');
      expect(adapter.requests[0].path, '/auth/sessions/s2');
      expect(adapter.requests[1].method, 'POST');
      expect(adapter.requests[1].path, '/auth/sessions/revoke-others');
    });

    test('changes the password with both values', () async {
      final (:repository, :adapter) = buildRepository((_) => {'data': {}});

      await repository.changePassword(
        currentPassword: 'old-pass',
        newPassword: 'new-pass-123',
      );

      expect(adapter.requests.single.path, '/auth/change-password');
      expect(adapter.requests.single.data, {
        'currentPassword': 'old-pass',
        'newPassword': 'new-pass-123',
      });
    });

    test('exports data and deletes the account with a password', () async {
      final (:repository, :adapter) = buildRepository(
        (options) => options.method == 'DELETE'
            ? {
                'data': {'deleted': true},
              }
            : {
                'data': {'id': 'user-1', 'email': 'dev@example.com'},
              },
      );

      final exported = await repository.exportData();
      expect(exported['email'], 'dev@example.com');
      expect(adapter.requests.last.path, '/users/me/export');

      await repository.deleteAccount(password: 'secret');
      expect(adapter.requests.last.method, 'DELETE');
      expect(adapter.requests.last.path, '/users/me');
      expect(adapter.requests.last.data, {'password': 'secret'});
    });
  });
}
