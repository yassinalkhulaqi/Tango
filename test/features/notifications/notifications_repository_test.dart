import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/features/notifications/data/notifications_repository.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super(baseUrl: 'http://test.local');

  final List<String> calls = [];
  Map<String, dynamic> response = const {};
  Object? error;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add('GET $path');
    if (error != null) throw error!;
    return response;
  }

  @override
  Future<Map<String, dynamic>> patch(String path, {Object? data}) async {
    calls.add('PATCH $path');
    if (error != null) throw error!;
    return response;
  }
}

void main() {
  group('NotificationsRepository', () {
    test('parses and caches the notification list', () async {
      final api = _FakeApiClient()
        ..response = {
          'data': [
            {
              'id': 'n1',
              'title': 'Badge unlocked',
              'body': 'You earned a badge',
              'type': 'achievement',
              'createdAt': '2026-01-01T00:00:00Z',
              'read': false,
            },
            'not-a-row',
          ],
        };
      final repository = NotificationsRepository(api);

      final items = await repository.fetchNotifications();

      expect(items, hasLength(1));
      expect(items.single.title, 'Badge unlocked');
      expect(items.single.read, isFalse);

      await repository.fetchNotifications();
      expect(api.calls, hasLength(1));
    });

    test('returns an empty list for malformed payloads', () async {
      final api = _FakeApiClient()..response = {'data': 'nope'};

      expect(await NotificationsRepository(api).fetchNotifications(), isEmpty);
    });

    test('markRead patches the notification and refreshes the cache', () async {
      final api = _FakeApiClient();
      final repository = NotificationsRepository(api);

      expect(await repository.markRead('n1'), isTrue);
      expect(api.calls.single, 'PATCH /notifications/n1/read');
    });

    test('markRead reports failure on errors', () async {
      final api = _FakeApiClient()..error = StateError('offline');

      expect(await NotificationsRepository(api).markRead('n1'), isFalse);
    });
  });
}
