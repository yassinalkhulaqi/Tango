import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'deep_links.dart';
import 'shell.dart';
import '../core/localization/app_localizations.dart';
import '../core/state/app_providers.dart';
import '../core/ui/missing_route_view.dart';
import '../core/theme/app_colors.dart';
import '../features/achievements/presentation/pages/connected_achievements_page.dart';
import '../features/admin/presentation/pages/admin_page.dart';
import '../features/authentication/presentation/controllers/mfa_controller.dart';
import '../features/authentication/presentation/pages/forgot_password_page.dart';
import '../features/authentication/presentation/pages/login_page.dart';
import '../features/authentication/presentation/pages/mfa_setup_page.dart';
import '../features/authentication/presentation/pages/recovery_codes_page.dart';
import '../features/authentication/presentation/pages/register_page.dart';
import '../features/authentication/presentation/pages/step_up_page.dart';
import '../features/authentication/presentation/pages/verify_2fa_page.dart';
import '../features/authentication/presentation/pages/verify_email_page.dart';
import '../features/courses/data/course_catalog_repository.dart';
import '../features/courses/domain/course_model.dart';
import '../features/courses/presentation/pages/course_detail_page.dart';
import '../features/courses/presentation/pages/courses_list_page.dart';
import '../features/home/presentation/pages/home_page.dart';
import '../features/leaderboard/presentation/pages/connected_leaderboard_page.dart';
import '../features/lesson_interactive/presentation/screens/lesson_player_screen.dart';
import '../features/notifications/presentation/pages/notification_preferences_page.dart';
import '../features/notifications/presentation/pages/notifications_page.dart';
import '../features/onboarding/presentation/pages/onboarding_page.dart';
import '../features/playground/presentation/pages/playground_page.dart';
import '../features/profile/presentation/pages/profile_page.dart';
import '../features/quiz/presentation/pages/connected_quiz_page.dart';
import '../features/search/presentation/pages/search_page.dart';
import '../features/review/presentation/pages/review_page.dart';
import '../features/settings/presentation/pages/change_password_page.dart';
import '../features/settings/presentation/pages/language_settings_page.dart';
import '../features/settings/presentation/pages/legal_page.dart';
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
  final status = ValueNotifier<AuthStatus>(ref.read(sessionProvider).status);
  ref.listen<AuthSession>(sessionProvider, (_, next) {
    if (status.value != next.status) status.value = next.status;
  });
  ref.onDispose(status.dispose);

  return GoRouter(
    initialLocation: AuthRedirect.splashPath,
    debugLogDiagnostics: false,
    refreshListenable: status,
    redirect: (context, state) {
      final normalized = DeepLinkParser.normalize(state.uri);
      final location = normalized ?? state.matchedLocation;
      final guard = AuthRedirect.resolve(
        status: status.value,
        location: location,
        from: state.uri.queryParameters['from'],
      );
      if (guard != null) return guard;
      if (normalized != null && normalized != state.matchedLocation) {
        return normalized;
      }
      return null;
    },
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
      ShellRoute(
        builder: (context, state, child) => AppShell(
          selectedIndex: shellIndexFor(state.matchedLocation),
          child: child,
        ),
        routes: [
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
              return CourseDetailRoute(
                courseId: state.pathParameters['id'] ?? '',
              );
            },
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
            path: '/profile',
            builder: (context, state) => const ProfilePage(),
          ),
        ],
      ),
      GoRoute(
        path: '/lesson/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'];
          if (id == null || id.isEmpty) return const MissingRouteView();
          return LessonPlayerScreen(lessonId: id);
        },
      ),
      GoRoute(
        path: '/quiz',
        builder: (context, state) {
          final id = state.uri.queryParameters['id'];
          if (id == null || id.isEmpty) return const MissingRouteView();
          return ConnectedQuizPage(quizId: id);
        },
      ),
      GoRoute(
        path: '/quiz/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'];
          if (id == null || id.isEmpty) return const MissingRouteView();
          return ConnectedQuizPage(quizId: id);
        },
      ),
      GoRoute(path: '/review', builder: (context, state) => const ReviewPage()),
      GoRoute(
        path: '/social',
        builder: (context, state) => const ConnectedSocialPage(),
      ),
      GoRoute(path: '/search', builder: (context, state) => const SearchPage()),
      GoRoute(path: '/admin', builder: (context, state) => const AdminPage()),
      GoRoute(
        path: '/achievements',
        builder: (context, state) => const ConnectedAchievementsPage(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsPage(),
      ),
      GoRoute(
        path: '/notification-preferences',
        builder: (context, state) => const NotificationPreferencesPage(),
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
        path: '/verify-email',
        builder: (context, state) => const VerifyEmailPage(),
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
        path: '/privacy',
        builder: (context, state) => LegalPage.privacy(),
      ),
      GoRoute(path: '/terms', builder: (context, state) => LegalPage.terms()),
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

/// Deep-link target: loads the course by id when the link carries no object.
class CourseDetailRoute extends ConsumerWidget {
  const CourseDetailRoute({super.key, required this.courseId});

  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final course = ref.watch(courseByIdProvider(courseId));
    final l10n = AppLocalizations.of(context);
    return course.when(
      loading: () => Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(semanticsLabel: l10n.loading),
        ),
      ),
      error: (_, _) => Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.errorTitle,
                style: const TextStyle(color: AppColors.textPrimary),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.invalidate(courseByIdProvider(courseId)),
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
      ),
      data: (value) => value == null
          ? Scaffold(
              backgroundColor: AppColors.background,
              body: Center(
                child: Text(
                  l10n.emptyTitle,
                  style: const TextStyle(color: AppColors.textPrimary),
                ),
              ),
            )
          : CourseDetailPage(course: value),
    );
  }
}

/// First route of the app. The splash holds briefly while the session is
/// restored, then hands off to onboarding/login or straight to the dashboard.
class SplashRoute extends ConsumerStatefulWidget {
  const SplashRoute({super.key});

  static const Duration hold = Duration(milliseconds: 900);

  @override
  ConsumerState<SplashRoute> createState() => _SplashRouteState();
}

class _SplashRouteState extends ConsumerState<SplashRoute> {
  Timer? _timer;
  bool _held = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(SplashRoute.hold, () {
      if (mounted) setState(() => _held = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final restored = ref.watch(sessionRestoredProvider);

    if (_held && restored is AsyncData && !_navigated) {
      _navigated = true;
      final status = ref.read(sessionProvider).status;
      final destination = status == AuthStatus.authenticated
          ? AuthRedirect.homePath
          : '/';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && context.mounted) context.go(destination);
      });
    }

    return PremiumSplashScreen(
      brandName: l10n.appName,
      tagline: l10n.appTagline,
    );
  }
}
