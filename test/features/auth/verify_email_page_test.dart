import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/network/api_exception.dart';
import 'package:tango/features/authentication/data/email_verification_repository.dart';
import 'package:tango/features/authentication/presentation/pages/verify_email_page.dart';

class _FakeRepo implements EmailVerificationRepository {
  _FakeRepo({this.verified = false, this.devToken, this.failCode});

  bool verified;
  String? devToken;
  String? failCode;
  final List<String> calls = <String>[];

  ApiException get _error =>
      ApiException(code: failCode!, message: 'mock failure', statusCode: 400);

  @override
  Future<EmailVerificationStatus> status() async {
    calls.add('status');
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

Widget _harness(_FakeRepo repository) {
  return ProviderScope(
    overrides: [
      emailVerificationRepositoryProvider.overrideWithValue(repository),
    ],
    child: const MaterialApp(
      localizationsDelegates: AppLocalizations.delegates,
      supportedLocales: [Locale('en')],
      home: VerifyEmailPage(),
    ),
  );
}

void main() {
  testWidgets('requests a code on open and prefills the dev token', (
    tester,
  ) async {
    final repository = _FakeRepo(devToken: 'tok-123');
    await tester.pumpWidget(_harness(repository));
    await tester.pumpAndSettle();

    expect(repository.calls, containsAllInOrder(['status', 'request']));
    expect(find.text('tok-123'), findsOneWidget);
  });

  testWidgets('verifies the token and shows the confirmed state', (
    tester,
  ) async {
    final repository = _FakeRepo(devToken: 'tok-123');
    await tester.pumpWidget(_harness(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('verify:tok-123'));
    expect(find.text('Your email is verified'), findsOneWidget);
  });

  testWidgets('an invalid token surfaces an error and keeps the form', (
    tester,
  ) async {
    final repository = _FakeRepo(
      devToken: 'bad',
      failCode: 'invalid_verification_token',
    );
    await tester.pumpWidget(_harness(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
    await tester.pumpAndSettle();

    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.text('Your email is verified'), findsNothing);
  });

  testWidgets('an already verified account does not request a new code', (
    tester,
  ) async {
    final repository = _FakeRepo(verified: true);
    await tester.pumpWidget(_harness(repository));
    await tester.pumpAndSettle();

    expect(repository.calls, ['status']);
    expect(find.text('Your email is verified'), findsOneWidget);
  });
}
