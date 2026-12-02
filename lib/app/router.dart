import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/localization/app_localizations.dart';
import '../core/state/app_providers.dart';
import '../core/theme/app_colors.dart';
import '../features/achievements/presentation/pages/connected_achievements_page.dart';
import '../features/authentication/presentation/controllers/mfa_controller.dart';
import '../features/authentication/presentation/pages/forgot_password_page.dart';
import '../features/authentication/presentation/pages/login_page.dart';
import '../features/authentication/presentation/pages/mfa_setup_page.dart';
import '../features/authentication/presentation/pages/recovery_codes_page.dart';
import '../features/authentication/presentation/pages/register_page.dart';
import '../features/authentication/presentation/pages/step_up_page.dart';
import '../features/authentication/presentation/pages/verify_2fa_page.dart';
import '../features/courses/domain/course_model.dart';
import '../features/courses/presentation/pages/course_detail_page.dart';
import '../features/courses/presentation/pages/courses_list_page.dart';
import '../features/home/presentation/pages/home_page.dart';
import '../features/leaderboard/presentation/pages/connected_leaderboard_page.dart';
import '../features/lesson_interactive/presentation/screens/lesson_player_screen.dart';
import '../features/notifications/presentation/pages/notifications_page.dart';
import '../features/onboarding/presentation/pages/onboarding_page.dart';
import '../features/playground/presentation/pages/playground_page.dart';
import '../features/profile/presentation/pages/profile_page.dart';
import '../features/quiz/presentation/pages/connected_quiz_page.dart';
import '../features/settings/presentation/pages/change_password_page.dart';
import '../features/settings/presentation/pages/language_settings_page.dart';
import '../features/settings/presentation/pages/security_settings_page.dart';
import '../features/settings/presentation/pages/trusted_devices_page.dart';
import '../features/splash/presentation/pages/premium_splash_screen.dart';
import '../features/social/presentation/pages/connected_social_page.dart';

class AuthRedirect {
  const AuthRedirect._();

  static const String splashPath = '/splash';
  static const String loginPath = '/login';
  static const String homePath = '/home';
  static const Set<String> authPaths = <String>{
    splashPath,
    loginPath,
    '/register',
    '/forgot-password',
    '/verify-2fa',
    '/step-up',
  };

  static bool isAuthPath(String path) => authPaths.contains(path);

  static String? safeReturnPath(String? path) {
    if (path == null || path.isEmpty) return null;
    if (!path.startsWith('/') || path.startsWith('//')) return null;
    if (path == '/' || isAuthPath(path)) return null;
    return path;
  }

  static String? resolve({
    required AuthStatus status,
    required String location,
    String? from,
  }) {
    if (status == AuthStatus.unknown) return null;
    if (location == splashPath) return null;
    if (status == AuthStatus.anonymous) {
      if (isAuthPath(location) || location == '/') return null;
      return '$loginPath?from=${Uri.encodeComponent(location)}';
    }
    if (location == '/' || isAuthPath(location)) {
      final destination = safeReturnPath(from) ?? homePath;
      return destination == location ? null : destination;
    }
    return null;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final status = ref.watch(sessionProvider.select((s) => s.status));

  return GoRouter(
    initialLocation: AuthRedirect.splashPath,
    debugLogDiagnostics: false,
    redirect: (context, state) => AuthRedirect.resolve(
      status: status,
      location: state.matchedLocation,
      from: state.uri.queryParameters['from'],
    ),
    errorBuilder: (context, state) {
      final l10n = AppLocalizations.of(context);
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.pageNotFound,
                style: TextStyle(color: AppColors.textPrimary, fontSize: 22),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => context.go('/home'),
                child: Text(l10n.backHome),
              ),
            ],
          ),
        ),
      );
    },
    routes: [
      GoRoute(
        path: AuthRedirect.splashPath,
        builder: (context, state) => const SplashRoute(),
      ),
      GoRoute(path: '/', builder: (context, state) => const OnboardingPage()),
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      GoRoute(path: '/home', builder: (context, state) => const HomePage()),
      GoRoute(
        path: '/courses',
        builder: (context, state) => const CoursesListPage(),
      ),
      GoRoute(
        path: '/courses/:id',
        builder: (context, state) {
          final course = state.extra;
          if (course is Course) {
            return CourseDetailPage(course: course);
          }
          return const CoursesListPage();
        },
      ),
      GoRoute(
        path: '/lesson/:id',
        builder: (context, state) => LessonPlayerScreen(
          lessonId: state.pathParameters['id'] ?? 'flutter-basics',
        ),
      ),
      GoRoute(
        path: '/quiz',
        builder: (context, state) =>
            const ConnectedQuizPage(quizId: 'dart-basics'),
      ),
      GoRoute(
        path: '/playground',
        builder: (context, state) => const PlaygroundPage(),
      ),
      GoRoute(
        path: '/leaderboard',
        builder: (context, state) => const ConnectedLeaderboardPage(),
      ),
      GoRoute(
        path: '/social',
        builder: (context, state) => const ConnectedSocialPage(),
      ),
      GoRoute(
        path: '/achievements',
        builder: (context, state) => const ConnectedAchievementsPage(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsPage(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(
        path: '/language',
        builder: (context, state) => LanguageSettingsPage(
          controller: ref.read(localeControllerProvider),
        ),
      ),
      GoRoute(
        path: '/verify-2fa',
        builder: (context, state) => Verify2faPage(
          flow: state.uri.queryParameters['flow'] == 'enrollment'
              ? MfaFlow.enrollment
              : MfaFlow.challenge,
          returnTo: state.uri.queryParameters['returnTo'],
        ),
      ),
      GoRoute(
        path: '/step-up',
        builder: (context, state) =>
            StepUpPage(returnTo: state.uri.queryParameters['returnTo']),
      ),
      GoRoute(
        path: '/mfa/setup',
        builder: (context, state) => const MfaSetupPage(),
      ),
      GoRoute(
        path: '/mfa/recovery',
        builder: (context, state) => const RecoveryCodesPage(),
      ),
      GoRoute(
        path: '/security',
        builder: (context, state) => const SecuritySettingsPage(),
      ),
      GoRoute(
        path: '/change-password',
        builder: (context, state) => const ChangePasswordPage(),
      ),
      GoRoute(
        path: '/trusted-devices',
        builder: (context, state) => const TrustedDevicesPage(),
      ),
    ],
  );
});

/// First route of the app. The splash holds briefly while the session is
/// restored, then hands off to onboarding/login or straight to the dashboard.
class SplashRoute extends ConsumerWidget {
  const SplashRoute({super.key});

  static const Duration hold = Duration(milliseconds: 900);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PremiumSplashScreen(
      brandName: l10n.appName,
      tagline: l10n.appTagline,
      hold: hold,
      onReady: () {
        final status = ref.read(sessionProvider).status;
        GoRouter.of(
          context,
        ).go(status == AuthStatus.authenticated ? AuthRedirect.homePath : '/');
      },
    );
  }
}
