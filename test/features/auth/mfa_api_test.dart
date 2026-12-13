import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/core/network/api_exception.dart';
import 'package:tango/features/authentication/data/auth_repository.dart';
import 'package:tango/features/authentication/data/mfa_repository.dart';

typedef Responder = Map<String, dynamic> Function(RequestOptions options);

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.responder);

  final Responder responder;
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final body = responder(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

({ApiClient api, _RecordingAdapter adapter}) buildApi(Responder responder) {
  final adapter = _RecordingAdapter(responder);
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
    ..httpClientAdapter = adapter;
  return (
    api: ApiClient(baseUrl: 'https://api.test/api/v1', dio: dio),
    adapter: adapter,
  );
}

void main() {
  group('ApiMfaGateway', () {
    test('reads the enabled flag', () async {
      final (:api, :adapter) = buildApi(
        (_) => {
          'data': {'enabled': true},
        },
      );
      final gateway = ApiMfaGateway(api, mfaToken: () => null);

      expect(await gateway.isEnabled(), isTrue);
      expect(adapter.requests.single.path, '/auth/mfa');
      expect(adapter.requests.single.method, 'GET');
    });

    test('maps enrollment payloads', () async {
      final (:api, :adapter) = buildApi(
        (_) => {
          'data': {
            'secret': 'JBSWY3DPEHPK3PXP',
            'otpauthUri': 'otpauth://totp/CodeBro?secret=JBSWY3DPEHPK3PXP',
          },
        },
      );
      final gateway = ApiMfaGateway(api, mfaToken: () => null);

      final enrollment = await gateway.beginEnrollment();
      expect(enrollment.secret, 'JBSWY3DPEHPK3PXP');
      expect(enrollment.otpauthUri, contains('otpauth://'));
      expect(enrollment.recoveryCodes, isEmpty);
      expect(adapter.requests.single.path, '/auth/mfa/enroll');
    });

    test('returns the recovery codes from confirm', () async {
      final (:api, :adapter) = buildApi(
        (_) => {
          'data': ['AAAA-BBBB', 'CCCC-DDDD'],
        },
      );
      final gateway = ApiMfaGateway(api, mfaToken: () => null);

      expect(await gateway.confirmEnrollment('123456'), [
        'AAAA-BBBB',
        'CCCC-DDDD',
      ]);
      expect(adapter.requests.single.data, {'code': '123456'});
    });

    test(
      'completes the challenge with the pending token and forwards tokens',
      () async {
        final (:api, :adapter) = buildApi(
          (_) => {
            'data': {
              'accessToken': 'access-1',
              'refreshToken': 'refresh-1',
              'user': {'id': 'user-1'},
            },
          },
        );
        Map<String, dynamic>? authenticated;
        final gateway = ApiMfaGateway(
          api,
          mfaToken: () => 'pending-token',
          onAuthenticated: (body) async => authenticated = body,
        );

        await gateway.verifyChallenge('123456');

        expect(adapter.requests.single.path, '/auth/mfa/challenge');
        expect(adapter.requests.single.data, {
          'mfaToken': 'pending-token',
          'code': '123456',
        });
        expect(authenticated, isNotNull);
      },
    );

    test('refuses to verify without a pending challenge token', () async {
      final (:api, adapter: _) = buildApi((_) => {'data': {}});
      final gateway = ApiMfaGateway(api, mfaToken: () => null);

      await expectLater(
        gateway.verifyChallenge('123456'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.code,
            'code',
            'mfa_token_missing',
          ),
        ),
      );
    });

    test('sends the code for disable, regenerate and step-up', () async {
      final (:api, :adapter) = buildApi(
        (options) => options.path == '/auth/mfa/recovery-codes'
            ? {
                'data': ['EEEE-FFFF'],
              }
            : {
                'data': {'verified': true},
              },
      );
      final gateway = ApiMfaGateway(api, mfaToken: () => null);

      await gateway.disable('123456');
      expect(await gateway.regenerateRecoveryCodes('234567'), ['EEEE-FFFF']);
      await gateway.verifyStepUpCode('345678');
      await gateway.stepUpWithPassword('Secret123!');

      expect(adapter.requests.map((request) => request.path), [
        '/auth/mfa/disable',
        '/auth/mfa/recovery-codes',
        '/auth/mfa/verify',
        '/auth/step-up',
      ]);
      expect(adapter.requests.last.data, {'password': 'Secret123!'});
    });
  });

  group('AuthRepository.login', () {
    test('returns an MFA challenge when the server requires it', () async {
      final (:api, adapter: _) = buildApi(
        (_) => {
          'data': {
            'mfaRequired': true,
            'mfaToken': 'challenge-token',
            'expiresIn': 300,
          },
        },
      );
      final repository = AuthRepository(api);

      final outcome = await repository.login('a@b.co', 'password');
      expect(outcome, isA<LoginMfaChallenge>());
      expect((outcome as LoginMfaChallenge).mfaToken, 'challenge-token');
      expect(outcome.expiresIn, 300);
    });

    test('returns the session when no MFA is required', () async {
      final (:api, adapter: _) = buildApi(
        (_) => {
          'data': {
            'accessToken': 'access-1',
            'refreshToken': 'refresh-1',
            'user': {'id': 'user-1'},
          },
        },
      );
      final repository = AuthRepository(api);

      final outcome = await repository.login('a@b.co', 'password');
      expect(outcome, isA<LoginSession>());
      final session = (outcome as LoginSession).session;
      expect(session.accessToken, 'access-1');
      expect(session.refreshToken, 'refresh-1');
      expect(session.userId, 'user-1');
    });

    test('rejects a challenge without a token', () async {
      final (:api, adapter: _) = buildApi(
        (_) => {
          'data': {'mfaRequired': true},
        },
      );
      final repository = AuthRepository(api);

      await expectLater(
        repository.login('a@b.co', 'password'),
        throwsA(isA<ApiException>()),
      );
    });
  });
}
