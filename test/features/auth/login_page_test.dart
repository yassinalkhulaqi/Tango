import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/core/network/api_exception.dart';
import 'package:tango/core/state/app_providers.dart';
import 'package:tango/features/authentication/data/auth_repository.dart';
import 'package:tango/features/authentication/presentation/pages/login_page.dart';
import 'package:tango/features/ui_components/widgets/premium_button.dart';

class InMemorySessionStore implements SessionStore {
  final Map<String, String> values = <String, String>{};

  @override
  Future<Map<String, String>> readAll() async => Map.of(values);

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

class FakeAuthRepository extends AuthRepository {
  FakeAuthRepository({this.outcome, this.error})
    : super(ApiClient(baseUrl: 'https://api.test/api/v1'));

  LoginOutcome? outcome;
  ApiException? error;
  final List<String> calls = <String>[];

  @override
  Future<LoginOutcome> login(String email, String password) async {
    calls.add('$email:$password');
    if (error != null) throw error!;
    return outcome!;
  }
}

Widget harness({
  required FakeAuthRepository repository,
  required InMemorySessionStore store,
}) {
  final router = GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/home', builder: (_, _) => const Text('home')),
      GoRoute(path: '/verify-2fa', builder: (_, _) => const Text('mfa')),
      GoRoute(path: '/register', builder: (_, _) => const Text('register')),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const Text('forgot'),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(repository),
      sessionStoreProvider.overrideWithValue(store),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      localizationsDelegates: AppLocalizations.delegates,
      supportedLocales: const [Locale('en')],
    ),
  );
}

Future<void> submit(
  WidgetTester tester, {
  String email = 'learner@codebro.app',
  String password = 'StrongPass123!',
}) async {
  await tester.enterText(find.byType(AuthTextField), email);
  await tester.enterText(find.byType(PasswordField), password);
  await tester.tap(find.byType(AuthButton));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders the login form', (tester) async {
    await tester.pumpWidget(
      harness(repository: FakeAuthRepository(), store: InMemorySessionStore()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AuthTextField), findsOneWidget);
    expect(find.byType(PasswordField), findsOneWidget);
    expect(find.byType(AuthButton), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('rejects an invalid email before calling the API', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    await tester.pumpWidget(
      harness(repository: repository, store: InMemorySessionStore()),
    );
    await tester.pumpAndSettle();

    await submit(tester, email: 'not-an-email');

    expect(repository.calls, isEmpty);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
  });

  testWidgets('requires a password', (tester) async {
    final repository = FakeAuthRepository();
    await tester.pumpWidget(
      harness(repository: repository, store: InMemorySessionStore()),
    );
    await tester.pumpAndSettle();

    await submit(tester, password: '');

    expect(repository.calls, isEmpty);
    expect(find.text('This field is required.'), findsOneWidget);
  });

  testWidgets('a successful login stores the session and opens home', (
    tester,
  ) async {
    final store = InMemorySessionStore();
    final repository = FakeAuthRepository(
      outcome: const LoginSession(
        AuthSession(
          accessToken: 'access-1',
          refreshToken: 'refresh-1',
          userId: 'user-1',
          status: AuthStatus.authenticated,
        ),
      ),
    );
    await tester.pumpWidget(harness(repository: repository, store: store));
    await tester.pumpAndSettle();

    await submit(tester);

    expect(find.text('home'), findsOneWidget);
    expect(store.values[SessionNotifier.accessTokenKey], 'access-1');
    expect(store.values[SessionNotifier.refreshTokenKey], 'refresh-1');
  });

  testWidgets('an MFA challenge routes to the 2FA screen', (tester) async {
    final repository = FakeAuthRepository(
      outcome: const LoginMfaChallenge(mfaToken: 'mfa-token-1'),
    );
    await tester.pumpWidget(
      harness(repository: repository, store: InMemorySessionStore()),
    );
    await tester.pumpAndSettle();

    await submit(tester);

    expect(find.text('mfa'), findsOneWidget);
  });

  testWidgets('API failures are surfaced in a snackbar', (tester) async {
    final repository = FakeAuthRepository(
      error: const ApiException(
        code: 'INVALID_CREDENTIALS',
        message: 'Invalid email or password',
        statusCode: 401,
      ),
    );
    await tester.pumpWidget(
      harness(repository: repository, store: InMemorySessionStore()),
    );
    await tester.pumpAndSettle();

    await submit(tester);

    expect(find.text('Invalid email or password'), findsOneWidget);
  });

  testWidgets('the social button is honest about the missing provider', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(repository: FakeAuthRepository(), store: InMemorySessionStore()),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(SocialButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SocialButton));
    await tester.pump();

    expect(find.text('Unavailable'), findsOneWidget);
  });

  testWidgets('unchecking remember me keeps the session in memory only', (
    tester,
  ) async {
    final store = InMemorySessionStore();
    final repository = FakeAuthRepository(
      outcome: const LoginSession(
        AuthSession(
          accessToken: 'access-1',
          refreshToken: 'refresh-1',
          status: AuthStatus.authenticated,
        ),
      ),
    );
    await tester.pumpWidget(harness(repository: repository, store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Remember me'));
    await tester.pump();
    await submit(tester);

    expect(find.text('home'), findsOneWidget);
    expect(store.values, isEmpty);
  });
}
