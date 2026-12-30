import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/features/notifications/data/notifications_repository.dart';
import 'package:tango/features/notifications/presentation/controllers/notification_preferences_controller.dart';

import '../../support/notification_preferences_fakes.dart';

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

void main() {
  ({NotificationsRepository repository, _RecordingAdapter adapter}) build(
    Map<String, dynamic> Function(RequestOptions options) responder,
  ) {
    final adapter = _RecordingAdapter(responder);
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
      ..httpClientAdapter = adapter;
    return (
      repository: NotificationsRepository(
        ApiClient(baseUrl: 'https://api.test/api/v1', dio: dio),
      ),
      adapter: adapter,
    );
  }

  group('repository', () {
    test('parses the preference matrix and quiet hours', () async {
      final built = build(
        (_) => {
          'data': {
            'types': [
              {'type': 'POST_LIKE', 'inApp': false, 'push': true},
            ],
            'quietHours': {
              'enabled': true,
              'startHour': 21,
              'endHour': 6,
              'timezone': 'Europe/Paris',
            },
          },
        },
      );

      final preferences = await built.repository.fetchPreferences();

      expect(built.adapter.requests.single.path, '/notifications/preferences');
      expect(preferences.types.single.type, 'POST_LIKE');
      expect(preferences.types.single.inApp, isFalse);
      expect(preferences.quietHours.timezone, 'Europe/Paris');
    });

    test('patches one type and re-reads the matrix', () async {
      final built = build((options) {
        if (options.method == 'GET') {
          return {
            'data': {
              'types': [],
              'quietHours': {'enabled': false},
            },
          };
        }
        return {
          'data': {'type': 'POST_LIKE', 'inApp': false},
        };
      });

      await built.repository.updatePreference('POST_LIKE', inApp: false);

      final patch = built.adapter.requests.first;
      expect(patch.method, 'PATCH');
      expect(patch.path, '/notifications/preferences/POST_LIKE');
      expect(patch.data, {'inApp': false});
      expect(built.adapter.requests.last.method, 'GET');
    });

    test('puts the quiet-hours window', () async {
      final built = build(
        (_) => {
          'data': {
            'enabled': true,
            'startHour': 22,
            'endHour': 7,
            'timezone': 'UTC',
          },
        },
      );

      final quiet = await built.repository.updateQuietHours(
        enabled: true,
        startHour: 22,
        endHour: 7,
      );

      final request = built.adapter.requests.single;
      expect(request.method, 'PUT');
      expect(request.path, '/notifications/quiet-hours');
      expect(request.data, {
        'enabled': true,
        'startHour': 22,
        'endHour': 7,
        'timezone': 'UTC',
      });
      expect(quiet.enabled, isTrue);
    });
  });

  group('controller', () {
    test('loads preferences', () async {
      final repository = FakeNotificationsRepository();
      final controller = NotificationPreferencesController(repository);
      addTearDown(controller.dispose);

      await controller.load();

      expect(controller.state.preferences?.types, hasLength(2));
      expect(controller.state.errorCode, isNull);
    });

    test(
      'optimistically flips a channel and keeps the server answer',
      () async {
        final repository = FakeNotificationsRepository();
        final controller = NotificationPreferencesController(repository);
        addTearDown(controller.dispose);
        await controller.load();

        final ok = await controller.setChannel('POST_LIKE', inApp: false);

        expect(ok, isTrue);
        expect(
          controller.state.preferences!.types
              .firstWhere((row) => row.type == 'POST_LIKE')
              .inApp,
          isFalse,
        );
      },
    );

    test('reverts the optimistic change when the server rejects it', () async {
      final repository = FakeNotificationsRepository();
      final controller = NotificationPreferencesController(repository);
      addTearDown(controller.dispose);
      await controller.load();
      repository.failCode = 'VALIDATION_ERROR';

      final ok = await controller.setChannel('POST_LIKE', inApp: false);

      expect(ok, isFalse);
      expect(controller.state.errorCode, 'VALIDATION_ERROR');
      expect(
        controller.state.preferences!.types
            .firstWhere((row) => row.type == 'POST_LIKE')
            .inApp,
        isTrue,
      );
    });

    test('saves quiet hours', () async {
      final repository = FakeNotificationsRepository();
      final controller = NotificationPreferencesController(repository);
      addTearDown(controller.dispose);
      await controller.load();

      final ok = await controller.saveQuietHours(
        enabled: true,
        startHour: 23,
        endHour: 6,
        timezone: 'Asia/Tokyo',
      );

      expect(ok, isTrue);
      expect(repository.calls, contains('quiet:true:23:6:Asia/Tokyo'));
      expect(controller.state.preferences?.quietHours.startHour, 23);
    });
  });
}
