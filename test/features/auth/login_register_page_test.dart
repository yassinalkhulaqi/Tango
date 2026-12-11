import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/core/network/api_exception.dart';
import 'package:tango/core/state/app_providers.dart';
import 'package:tango/features/authentication/data/auth_repository.dart';
import 'package:tango/features/authentication/presentation/pages/login_page.dart';
import 'package:tango/features/authentication/presentation/pages/register_page.dart';
import 'package:tango/features/ui_components/widgets/ui_components.dart';

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository() : super(ApiClient(baseUrl: 'http://test.local'));

  final List<String> calls = [];
  Object? error;
  AuthSession result = const AuthSession(
    accessToken: 'a',
    refreshToken: 'r',
    userId: 'u',
    status: AuthStatus.authenticated,
  );

  @override
  Future<AuthSession> login(String email, String password) async {
    calls.add('login $email');
    if (error != null) throw error!;
    return result;
  }

  @override
  Future<AuthSession> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    calls.add('register $displayName $email');
    if (error != null) throw error!;
    return result;
  }
}

Widget _app({
  required String initialLocation,
  required List<Override> overrides,
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const Scaffold(body: Text('forgot-screen')),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('home-screen')),
      ),
    ],
  );
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(
      routerConfig: router,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.delegates,
      supportedLocales: AppLocale.supportedLocales,
    ),
  );
}

Future<void> _pumpWidget(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pumpAndSettle();
}

void main() {
  group('LoginPage', () {
    testWidgets('renders the login form', (tester) async {
      await _pumpWidget(
        tester,
        _app(
          initialLocation: '/login',
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          ],
        ),
      );

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('dev@codebro.dev'), findsOneWidget);
      expect(find.widgetWithText(AuthButton, 'Login'), findsOneWidget);
      expect(find.text('Remember me'), findsOneWidget);
      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
    });

    testWidgets('toggles password visibility and remember me', (tester) async {
      await _pumpWidget(
        tester,
        _app(
          initialLocation: '/login',
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          ],
        ),
      );

      expect(
        tester.widget<PasswordField>(find.byType(PasswordField)).obscureText,
        isTrue,
      );
      expect(find.byIcon(Icons.check_rounded), findsNothing);

      await tester.tap(find.byIcon(Icons.visibility_off_rounded));
      await tester.pumpAndSettle();
      expect(
        tester.widget<PasswordField>(find.byType(PasswordField)).obscureText,
        isFalse,
      );

      await tester.tap(find.text('Remember me'));
      await tester.pump();
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('navigates to the forgot-password route', (tester) async {
      await _pumpWidget(
        tester,
        _app(
          initialLocation: '/login',
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          ],
        ),
      );

      await tester.tap(find.text('Forgot Password?'));
      await tester.pumpAndSettle();

      expect(find.text('forgot-screen'), findsOneWidget);
    });

    testWidgets('shows an error snackbar when login fails', (tester) async {
      final repository = _FakeAuthRepository()
        ..error = const ApiException(
          code: 'INVALID_CREDENTIALS',
          message: 'Wrong email or password',
        );
      await _pumpWidget(
        tester,
        _app(
          initialLocation: '/login',
          overrides: [authRepositoryProvider.overrideWithValue(repository)],
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), 'me@test.dev');
      await tester.enterText(find.byType(TextField).at(1), 'secret');
      await tester.tap(find.widgetWithText(AuthButton, 'Login'));
      await tester.pumpAndSettle();

      expect(find.text('Wrong email or password'), findsOneWidget);
      expect(repository.calls.single, 'login me@test.dev');
    });
  });

  group('RegisterPage', () {
    testWidgets('renders the registration form', (tester) async {
      await _pumpWidget(
        tester,
        _app(
          initialLocation: '/register',
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          ],
        ),
      );

      expect(find.text('Create Your Account'), findsOneWidget);
      expect(find.text('John Doe'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(4));
      expect(find.widgetWithText(AuthButton, 'Create Account'), findsOneWidget);
      expect(find.text('Already have an account?'), findsNothing);
    });

    testWidgets('registers and returns to login', (tester) async {
      final repository = _FakeAuthRepository();
      await _pumpWidget(
        tester,
        _app(
          initialLocation: '/register',
          overrides: [authRepositoryProvider.overrideWithValue(repository)],
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), 'Ada');
      await tester.enterText(find.byType(TextField).at(1), 'ada@test.dev');
      await tester.enterText(find.byType(TextField).at(2), 'secret123');
      await tester.enterText(find.byType(TextField).at(3), 'secret123');
      await tester.ensureVisible(
        find.widgetWithText(AuthButton, 'Create Account'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AuthButton, 'Create Account'));
      await tester.pumpAndSettle();

      expect(repository.calls.single, 'register Ada ada@test.dev');
      expect(find.text('Account created! Welcome to CodeBro.'), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('shows an error snackbar when registration fails', (
      tester,
    ) async {
      final repository = _FakeAuthRepository()
        ..error = const ApiException(
          code: 'EMAIL_IN_USE',
          message: 'Email already registered',
        );
      await _pumpWidget(
        tester,
        _app(
          initialLocation: '/register',
          overrides: [authRepositoryProvider.overrideWithValue(repository)],
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), 'Ada');
      await tester.enterText(find.byType(TextField).at(1), 'ada@test.dev');
      await tester.enterText(find.byType(TextField).at(2), 'secret123');
      await tester.enterText(find.byType(TextField).at(3), 'secret123');
      await tester.ensureVisible(
        find.widgetWithText(AuthButton, 'Create Account'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AuthButton, 'Create Account'));
      await tester.pumpAndSettle();

      expect(find.text('Email already registered'), findsOneWidget);
    });
  });
}
