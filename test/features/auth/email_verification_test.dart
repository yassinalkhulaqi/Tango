import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/core/network/api_exception.dart';
import 'package:tango/features/authentication/data/email_verification_repository.dart';
import 'package:tango/features/authentication/presentation/controllers/email_verification_controller.dart';
import 'package:tango/features/authentication/presentation/widgets/email_verification_banner.dart';

class _FakeEmailVerificationRepository implements EmailVerificationRepository {
  _FakeEmailVerificationRepository({
    this.verified = false,
    this.devToken,
    this.failCode,
  });

  bool verified;
  String? devToken;
  String? failCode;
  final List<String> calls = <String>[];

  ApiException get _error =>
      ApiException(code: failCode!, message: 'mock failure', statusCode: 400);

  @override
  Future<EmailVerificationStatus> status() async {
    calls.add('status');
    if (failCode != null) throw _error;
    return EmailVerificationStatus(
      email: 'learner@codebro.app',
      verified: verified,
    );
  }

  @override
  Future<EmailVerificationRequest> request() async {
    calls.add('request');
    if (failCode != null) throw _error;
    return EmailVerificationRequest(
      alreadyVerified: verified,
      devToken: verified ? null : devToken,
    );
  }

  @override
  Future<void> verify(String token) async {
    calls.add('verify:$token');
    if (failCode != null) throw _error;
    verified = true;
  }
}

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
  group('EmailVerificationController', () {
    test('loads the status once and marks an unverified address', () async {
      final repository = _FakeEmailVerificationRepository();
      final controller = EmailVerificationController(repository);

      await controller.load();
      await controller.load();

      expect(repository.calls.where((c) => c == 'status'), hasLength(1));
      expect(controller.state.verified, isFalse);
      expect(controller.state.needsVerification, isTrue);
      expect(controller.state.email, 'learner@codebro.app');
      controller.dispose();
    });

    test('reloads when forced', () async {
      final repository = _FakeEmailVerificationRepository();
      final controller = EmailVerificationController(repository);

      await controller.load();
      await controller.load(force: true);

      expect(repository.calls.where((c) => c == 'status'), hasLength(2));
      controller.dispose();
    });

    test('request keeps the development token for the form', () async {
      final repository = _FakeEmailVerificationRepository(devToken: 'abc123');
      final controller = EmailVerificationController(repository);

      final ok = await controller.request();

      expect(ok, isTrue);
      expect(controller.state.devToken, 'abc123');
      controller.dispose();
    });

    test('request for a verified address settles as verified', () async {
      final repository = _FakeEmailVerificationRepository(verified: true);
      final controller = EmailVerificationController(repository);

      await controller.request();

      expect(controller.state.verified, isTrue);
      expect(controller.state.phase, EmailVerificationPhase.verified);
      controller.dispose();
    });

    test(
      'verify succeeds, confirms the address and clears the token',
      () async {
        final repository = _FakeEmailVerificationRepository(devToken: 'abc123');
        final controller = EmailVerificationController(repository);
        await controller.request();

        final ok = await controller.verify(' abc123 ');

        expect(ok, isTrue);
        expect(repository.calls, contains('verify:abc123'));
        expect(controller.state.verified, isTrue);
        expect(controller.state.devToken, isNull);
        controller.dispose();
      },
    );

    test('verify rejects an empty token without a network call', () async {
      final repository = _FakeEmailVerificationRepository();
      final controller = EmailVerificationController(repository);

      final ok = await controller.verify('   ');

      expect(ok, isFalse);
      expect(repository.calls, isEmpty);
      expect(controller.state.errorCode, 'invalid_verification_token');
      controller.dispose();
    });

    test('server failures surface their error code', () async {
      final repository = _FakeEmailVerificationRepository(
        failCode: 'invalid_verification_token',
      );
      final controller = EmailVerificationController(repository);

      final ok = await controller.verify('deadbeef');

      expect(ok, isFalse);
      expect(controller.state.errorCode, 'invalid_verification_token');
      expect(controller.state.phase, EmailVerificationPhase.failure);
      controller.dispose();
    });
  });

  group('ApiEmailVerificationRepository', () {
    ({ApiEmailVerificationRepository repository, _RecordingAdapter adapter})
    build(Map<String, dynamic> Function(RequestOptions options) responder) {
      final adapter = _RecordingAdapter(responder);
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
        ..httpClientAdapter = adapter;
      final api = ApiClient(baseUrl: 'https://api.test/api/v1', dio: dio);
      return (
        repository: ApiEmailVerificationRepository(api),
        adapter: adapter,
      );
    }

    test('parses the status envelope', () async {
      final built = build(
        (_) => {
          'data': {'email': 'learner@codebro.app', 'verified': true},
        },
      );

      final status = await built.repository.status();

      expect(built.adapter.requests.single.path, '/auth/email/status');
      expect(status.email, 'learner@codebro.app');
      expect(status.verified, isTrue);
    });

    test('parses a request response with and without a dev token', () async {
      final withToken = build(
        (_) => {
          'data': {
            'accepted': true,
            'alreadyVerified': false,
            'verificationToken': 'tok',
          },
        },
      );
      final parsed = await withToken.repository.request();
      expect(parsed.alreadyVerified, isFalse);
      expect(parsed.devToken, 'tok');

      final withoutToken = build(
        (_) => {
          'data': {'accepted': true, 'alreadyVerified': true},
        },
      );
      final plain = await withoutToken.repository.request();
      expect(plain.alreadyVerified, isTrue);
      expect(plain.devToken, isNull);
    });

    test('posts the token to the public verify endpoint', () async {
      final built = build(
        (_) => {
          'data': {'verified': true},
        },
      );

      await built.repository.verify('tok-1');

      final request = built.adapter.requests.single;
      expect(request.path, '/auth/email/verify');
      expect(request.data, {'token': 'tok-1'});
    });
  });

  group('EmailVerificationBanner', () {
    Widget host(EmailVerificationRepository repository) {
      return ProviderScope(
        overrides: [
          emailVerificationRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.delegates,
          supportedLocales: [Locale('en')],
          home: Scaffold(body: EmailVerificationBanner()),
        ),
      );
    }

    testWidgets('renders the prompt for an unverified address', (tester) async {
      await tester.pumpWidget(host(_FakeEmailVerificationRepository()));
      await tester.pumpAndSettle();

      expect(find.text('Verify your email'), findsOneWidget);
      expect(
        find.text('Verify your email to secure your account'),
        findsOneWidget,
      );
    });

    testWidgets('stays hidden once the address is verified', (tester) async {
      await tester.pumpWidget(
        host(_FakeEmailVerificationRepository(verified: true)),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Verify your email to secure your account'),
        findsNothing,
      );
    });
  });
}
