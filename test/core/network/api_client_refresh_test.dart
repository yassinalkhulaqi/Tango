import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_client.dart';

class _AuthAwareAdapter implements HttpClientAdapter {
  _AuthAwareAdapter(this.validToken);

  final String validToken;
  int unauthorized = 0;
  int authorized = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final header = options.headers['Authorization']?.toString();
    if (header != 'Bearer $validToken') {
      unauthorized++;
      return ResponseBody.fromString(
        jsonEncode({
          'error': {'code': 'UNAUTHENTICATED', 'message': 'expired'},
        }),
        401,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    authorized++;
    return ResponseBody.fromString(
      jsonEncode({
        'data': {'path': options.path},
      }),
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
  group('ApiClient token refresh', () {
    test(
      'refreshes once for concurrent 401 responses (single flight)',
      () async {
        final adapter = _AuthAwareAdapter('fresh');
        final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
          ..httpClientAdapter = adapter;
        final api = ApiClient(baseUrl: 'https://api.test/api/v1', dio: dio);
        api.setAccessToken('stale');
        var refreshes = 0;
        api.setTokenRefresher(() async {
          refreshes++;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return 'fresh';
        });

        final results = await Future.wait([
          api.get('/one'),
          api.get('/two'),
          api.get('/three'),
        ]);

        expect(refreshes, 1);
        expect(adapter.unauthorized, 3);
        expect(adapter.authorized, 3);
        expect(results.map((result) => result['data']).toList(), [
          {'path': '/one'},
          {'path': '/two'},
          {'path': '/three'},
        ]);
      },
    );

    test('surfaces the original 401 when refreshing fails', () async {
      final adapter = _AuthAwareAdapter('fresh');
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
        ..httpClientAdapter = adapter;
      final api = ApiClient(baseUrl: 'https://api.test/api/v1', dio: dio);
      api.setAccessToken('stale');
      api.setTokenRefresher(() async => null);

      await expectLater(api.get('/one'), throwsA(anything));
      expect(adapter.unauthorized, 1);
      expect(adapter.authorized, 0);
    });

    test('retries idempotent 5xx responses with backoff', () async {
      var calls = 0;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
        ..httpClientAdapter = _FlakyAdapter(() {
          calls++;
          return calls < 3 ? 503 : 200;
        });
      final api = ApiClient(
        baseUrl: 'https://api.test/api/v1',
        dio: dio,
        retryConfig: const RetryConfig(baseDelay: Duration(milliseconds: 1)),
      );

      final result = await api.get('/flaky');

      expect(calls, 3);
      expect(result['data'], {'attempt': 3});
    });

    test('does not retry non-idempotent requests', () async {
      var calls = 0;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
        ..httpClientAdapter = _FlakyAdapter(() {
          calls++;
          return 503;
        });
      final api = ApiClient(
        baseUrl: 'https://api.test/api/v1',
        dio: dio,
        retryConfig: const RetryConfig(baseDelay: Duration(milliseconds: 1)),
      );

      await expectLater(api.post('/mutate', data: {}), throwsA(anything));
      expect(calls, 1);
    });
  });
}

class _FlakyAdapter implements HttpClientAdapter {
  _FlakyAdapter(this.statusForCall);

  final int Function() statusForCall;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    final status = statusForCall();
    if (status >= 400) {
      return ResponseBody.fromString(
        jsonEncode({
          'error': {'code': 'HTTP_$status', 'message': 'server error'},
        }),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode({
        'data': {'attempt': calls},
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
