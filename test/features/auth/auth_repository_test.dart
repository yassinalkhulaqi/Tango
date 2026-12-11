import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/core/network/api_exception.dart';
import 'package:tango/core/state/app_providers.dart';
import 'package:tango/features/authentication/data/auth_repository.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super(baseUrl: 'http://test.local');

  final List<String> calls = [];
  Map<String, dynamic> response = const {};
  Object? error;

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add('POST $path $data');
    if (error != null) throw error!;
    return response;
  }
}

void main() {
  group('parseAuthSession', () {
    test('reads flat token fields', () {
      final session = parseAuthSession({
        'accessToken': 'a',
        'refreshToken': 'r',
        'userId': 'u',
      });

      expect(session.accessToken, 'a');
      expect(session.refreshToken, 'r');
      expect(session.userId, 'u');
      expect(session.status, AuthStatus.authenticated);
    });

    test('reads nested data with a tokens map and user object', () {
      final session = parseAuthSession({
        'data': {
          'tokens': {'access_token': 'a', 'refresh_token': 'r'},
          'user': {'_id': 'u1'},
        },
      });

      expect(session.accessToken, 'a');
      expect(session.refreshToken, 'r');
      expect(session.userId, 'u1');
    });

    test('reads the first row when data is a list', () {
      final session = parseAuthSession({
        'data': [
          {'token': 'a'},
        ],
      });

      expect(session.accessToken, 'a');
    });

    test('reads a top-level tokens map', () {
      final session = parseAuthSession({
        'tokens': {'accessToken': 'a'},
      });

      expect(session.accessToken, 'a');
    });

    test('throws when no access token is present', () {
      expect(
        () => parseAuthSession({'refreshToken': 'r'}),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'missing_token'),
        ),
      );
    });
  });

  group('AuthRepository', () {
    test('login posts credentials and parses the session', () async {
      final api = _FakeApiClient()
        ..response = {
          'data': {
            'accessToken': 'a',
            'refreshToken': 'r',
            'user': {'id': 'u'},
          },
        };
      final repository = AuthRepository(api);

      final session = await repository.login('me@test.dev', 'secret');

      expect(session.accessToken, 'a');
      expect(session.userId, 'u');
      expect(api.calls.single, contains('/auth/login'));
      expect(api.calls.single, contains('me@test.dev'));
    });

    test('register posts the display name, email and password', () async {
      final api = _FakeApiClient()..response = {'accessToken': 'a'};
      final repository = AuthRepository(api);

      final session = await repository.register(
        displayName: 'Ada',
        email: 'ada@test.dev',
        password: 'secret',
      );

      expect(session.accessToken, 'a');
      expect(api.calls.single, contains('/auth/register'));
      expect(api.calls.single, contains('Ada'));
    });

    test('refresh posts the refresh token', () async {
      final api = _FakeApiClient()..response = {'accessToken': 'new'};
      final repository = AuthRepository(api);

      final session = await repository.refresh('old-refresh');

      expect(session.accessToken, 'new');
      expect(api.calls.single, contains('/auth/refresh'));
      expect(api.calls.single, contains('old-refresh'));
    });

    test('logout swallows unauthorized and missing endpoints', () async {
      final api = _FakeApiClient()
        ..error = const ApiException(
          code: 'UNAUTHORIZED',
          message: 'expired',
          statusCode: 401,
        );
      final repository = AuthRepository(api);

      await repository.logout();

      api.error = const ApiException(
        code: 'NOT_FOUND',
        message: 'gone',
        statusCode: 404,
      );
      await repository.logout();
    });

    test('logout rethrows other errors', () async {
      final api = _FakeApiClient()
        ..error = const ApiException(
          code: 'SERVER',
          message: 'boom',
          statusCode: 500,
        );
      final repository = AuthRepository(api);

      expect(repository.logout(), throwsA(isA<ApiException>()));
    });

    test('restoreSession runs the restorer then reads the session', () async {
      var restored = false;
      const stored = AuthSession(
        accessToken: 'a',
        status: AuthStatus.authenticated,
      );
      final repository = AuthRepository(
        _FakeApiClient(),
        sessionReader: () => stored,
        restorer: () async => restored = true,
      );

      final session = await repository.restoreSession();

      expect(restored, isTrue);
      expect(session.accessToken, 'a');
    });

    test('restoreSession defaults to anonymous without a reader', () async {
      final repository = AuthRepository(_FakeApiClient());

      final session = await repository.restoreSession();

      expect(session.status, AuthStatus.anonymous);
    });
  });
}
