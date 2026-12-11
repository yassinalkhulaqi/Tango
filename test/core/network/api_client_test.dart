import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/core/network/api_exception.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

ApiClient _client(
  _FakeAdapter adapter, {
  RetryConfig retryConfig = const RetryConfig(baseDelay: Duration.zero),
}) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = adapter;
  return ApiClient(
    baseUrl: 'http://test.local',
    dio: dio,
    retryConfig: retryConfig,
  );
}

void main() {
  group('ApiClient requests', () {
    test('returns the decoded JSON body', () async {
      final adapter = _FakeAdapter((_) async => _json({'data': 1}));
      final client = _client(adapter);

      expect(await client.get('/thing'), {'data': 1});
    });

    test('sends the bearer token once one is set', () async {
      final adapter = _FakeAdapter((_) async => _json({'ok': true}));
      final client = _client(adapter)..setAccessToken('token-123');

      await client.get('/thing');

      expect(
        adapter.requests.single.headers['Authorization'],
        'Bearer token-123',
      );
    });

    test('passes query parameters and bodies through', () async {
      final adapter = _FakeAdapter((_) async => _json({'ok': true}));
      final client = _client(adapter);

      await client.get('/thing', queryParameters: {'page': 2});
      await client.post('/thing', data: {'name': 'x'});

      expect(adapter.requests[0].queryParameters, {'page': 2});
      expect(adapter.requests[1].data, {'name': 'x'});
      expect(adapter.requests[1].method, 'POST');
    });

    test('rejects non-map responses with bad_response', () async {
      final adapter = _FakeAdapter(
        (_) async => ResponseBody.fromString('plain text', 200),
      );
      final client = _client(adapter);

      expect(
        client.get('/thing'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'bad_response'),
        ),
      );
    });

    test('getList parses the envelope', () async {
      final adapter = _FakeAdapter(
        (_) async => _json({
          'data': [
            {'id': '1'},
            {'id': '2'},
          ],
          'meta': {'hasMore': true},
        }),
      );
      final client = _client(adapter);

      final envelope = await client.getList<int>(
        '/things',
        fromJson: (json) => int.parse(json['id'] as String),
      );

      expect(envelope.items, [1, 2]);
      expect(envelope.meta.hasMore, isTrue);
    });
  });

  group('ApiClient error mapping', () {
    test('maps an API error envelope', () async {
      final adapter = _FakeAdapter(
        (_) async => _json({
          'error': {'code': 'NOT_FOUND', 'message': 'Missing'},
        }, status: 404),
      );
      final client = _client(adapter);

      expect(
        client.get('/thing'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.code, 'code', 'NOT_FOUND')
              .having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
    });

    test('maps connection errors to network_unreachable', () async {
      final adapter = _FakeAdapter(
        (options) async => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        ),
      );
      final client = _client(adapter);

      expect(
        client.get('/thing'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.code,
            'code',
            'network_unreachable',
          ),
        ),
      );
    });

    test('maps timeouts to network_timeout', () async {
      final adapter = _FakeAdapter(
        (options) async => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionTimeout,
        ),
      );
      final client = _client(adapter);

      expect(
        client.get('/thing'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'network_timeout'),
        ),
      );
    });
  });

  group('ApiClient retries', () {
    test('GET retries server errors and eventually succeeds', () async {
      var calls = 0;
      final adapter = _FakeAdapter((_) async {
        calls++;
        return calls < 3
            ? _json({'error': 'boom'}, status: 500)
            : _json({'ok': 1});
      });
      final client = _client(adapter);

      expect(await client.get('/thing'), {'ok': 1});
      expect(adapter.requests, hasLength(3));
    });

    test('POST is not retried', () async {
      var calls = 0;
      final adapter = _FakeAdapter((_) async {
        calls++;
        return _json({'error': 'boom'}, status: 500);
      });
      final client = _client(adapter);

      await expectLater(client.post('/thing'), throwsA(isA<ApiException>()));
      expect(calls, 1);
    });

    test('stops retrying after maxRetries', () async {
      final adapter = _FakeAdapter(
        (_) async => _json({'error': 'boom'}, status: 503),
      );
      final client = _client(
        adapter,
        retryConfig: const RetryConfig(maxRetries: 2, baseDelay: Duration.zero),
      );

      await expectLater(client.get('/thing'), throwsA(isA<ApiException>()));
      expect(adapter.requests, hasLength(3));
    });
  });

  group('ApiClient token refresh', () {
    test('refreshes on 401 and retries with the new token', () async {
      var calls = 0;
      final adapter = _FakeAdapter((options) async {
        calls++;
        if (calls == 1) {
          return _json({
            'error': {'code': 'UNAUTHORIZED', 'message': 'expired'},
          }, status: 401);
        }
        return _json({'ok': options.headers['Authorization']});
      });
      final client = _client(adapter)..setAccessToken('old-token');
      client.setTokenRefresher(() async => 'new-token');

      final body = await client.get('/thing');

      expect(body['ok'], 'Bearer new-token');
      expect(calls, 2);
    });

    test('does not refresh without a refresher', () async {
      final adapter = _FakeAdapter(
        (_) async => _json({
          'error': {'code': 'UNAUTHORIZED', 'message': 'expired'},
        }, status: 401),
      );
      final client = _client(adapter);

      await expectLater(client.get('/thing'), throwsA(isA<ApiException>()));
      expect(adapter.requests, hasLength(1));
    });

    test('coalesces concurrent refreshes into one call', () async {
      var refreshes = 0;
      var calls = 0;
      final adapter = _FakeAdapter((options) async {
        calls++;
        final authorized = options.headers['Authorization'] == 'Bearer fresh';
        if (!authorized) {
          return _json({
            'error': {'code': 'UNAUTHORIZED', 'message': 'expired'},
          }, status: 401);
        }
        return _json({'ok': true});
      });
      final client = _client(adapter)..setAccessToken('stale');
      client.setTokenRefresher(() async {
        refreshes++;
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return 'fresh';
      });

      await Future.wait([client.get('/a'), client.get('/b')]);

      expect(refreshes, 1);
      expect(calls, greaterThanOrEqualTo(4));
    });

    test('keeps the old token when the refresher fails', () async {
      final adapter = _FakeAdapter(
        (_) async => _json({
          'error': {'code': 'UNAUTHORIZED', 'message': 'expired'},
        }, status: 401),
      );
      final client = _client(adapter)..setAccessToken('stale');
      client.setTokenRefresher(() async => throw StateError('no refresh'));

      await expectLater(client.get('/thing'), throwsA(isA<ApiException>()));
      expect(adapter.requests, hasLength(1));
    });
  });
}
