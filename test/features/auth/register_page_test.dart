import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/core/network/api_exception.dart';
import 'package:tango/core/state/app_providers.dart';
import 'package:tango/features/authentication/data/auth_repository.dart';
import 'package:tango/features/authentication/presentation/pages/register_page.dart';
import 'package:tango/features/ui_components/widgets/premium_button.dart';

class _MemoryStore implements SessionStore {
  final Map<String, String> values = <String, String>{};
  @override
  Future<Map<String, String>> readAll() async => Map.of(values);
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({this.error})
    : super(ApiClient(baseUrl: 'https://api.test/api/v1'));

  ApiException? error;
  final List<String> calls = <String>[];

  @override
  Future<AuthSession> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    calls.add('$displayName:$email:$password');
    if (error != null) throw error!;
    return const AuthSession(
      accessToken: 'a',
      refreshToken: 'r',
      status: AuthStatus.authenticated,
    );
  }
}

Widget _harness(_FakeAuthRepository repository) {
  final router = GoRouter(
    initialLocation: '/register',
    routes: [
      GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
      GoRoute(path: '/login', builder: (_, _) => const Text('login')),
    ],
  );
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(repository),
      sessionStoreProvider.overrideWithValue(_MemoryStore()),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      localizationsDelegates: AppLocalizations.delegates,
      supportedLocales: const [Locale('en')],
    ),
  );
}

Future<void> _fill(
  WidgetTester tester, {
  String name = 'Dev Learner',
  String email = 'learner@codebro.app',
  String password = 'StrongPass123!',
  String? confirm,
  bool acceptTerms = true,
}) async {
  final fields = find.byType(AuthTextField);
  await tester.enterText(fields.at(0), name);
  await tester.enterText(fields.at(1), email);
  final passwords = find.byType(PasswordField);
  await tester.enterText(passwords.at(0), password);
  await tester.enterText(passwords.at(1), confirm ?? password);
  if (acceptTerms) {
    final terms = find.text('I accept the Terms and Conditions');
    await tester.ensureVisible(terms);
    await tester.pumpAndSettle();
    await tester.tap(terms);
    await tester.pump();
  }
  await tester.ensureVisible(find.byType(AuthButton));
  await tester.tap(find.byType(AuthButton));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders the registration form', (tester) async {
    await tester.pumpWidget(_harness(_FakeAuthRepository()));
    await tester.pumpAndSettle();

    expect(find.byType(AuthTextField), findsNWidgets(2));
    expect(find.byType(PasswordField), findsNWidgets(2));
    expect(find.text('Create Your Account'), findsOneWidget);
  });

  testWidgets('validates every field before calling the API', (tester) async {
    final repository = _FakeAuthRepository();
    await tester.pumpWidget(_harness(repository));
    await tester.pumpAndSettle();

    await _fill(
      tester,
      name: 'D',
      email: 'nope',
      password: 'short',
      confirm: 'different',
      acceptTerms: false,
    );

    expect(repository.calls, isEmpty);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(
      find.text('Password must be at least 8 characters.'),
      findsOneWidget,
    );
    expect(find.text('The passwords do not match.'), findsOneWidget);
    expect(find.text('Name must be at least 2 characters.'), findsOneWidget);
  });

  testWidgets('requires accepting the terms', (tester) async {
    final repository = _FakeAuthRepository();
    await tester.pumpWidget(_harness(repository));
    await tester.pumpAndSettle();

    await _fill(tester, acceptTerms: false);

    expect(repository.calls, isEmpty);
  });

  testWidgets('registers and returns to login on success', (tester) async {
    final repository = _FakeAuthRepository();
    await tester.pumpWidget(_harness(repository));
    await tester.pumpAndSettle();

    await _fill(tester);

    expect(
      repository.calls.single,
      startsWith('Dev Learner:learner@codebro.app:'),
    );
    expect(find.text('login'), findsOneWidget);
  });

  testWidgets('surfaces API errors in a snackbar', (tester) async {
    final repository = _FakeAuthRepository(
      error: const ApiException(
        code: 'EMAIL_IN_USE',
        message: 'Email is already registered',
        statusCode: 409,
      ),
    );
    await tester.pumpWidget(_harness(repository));
    await tester.pumpAndSettle();

    await _fill(tester);

    expect(find.text('Email is already registered'), findsOneWidget);
  });
}
