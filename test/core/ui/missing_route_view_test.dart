import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/ui/missing_route_view.dart';

Widget harness() {
  final router = GoRouter(
    initialLocation: '/missing',
    routes: [
      GoRoute(path: '/missing', builder: (_, _) => const MissingRouteView()),
      GoRoute(path: '/home', builder: (_, _) => const Text('home')),
    ],
  );
  return MaterialApp.router(
    routerConfig: router,
    localizationsDelegates: AppLocalizations.delegates,
    supportedLocales: const [Locale('en')],
  );
}

void main() {
  testWidgets('explains the dead end and returns home', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    expect(find.text('Nothing here yet'), findsOneWidget);
    expect(find.text('Your learning journey starts here.'), findsOneWidget);

    await tester.tap(find.text('Back home'));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('accepts a specific explanation', (tester) async {
    final router = GoRouter(
      initialLocation: '/missing',
      routes: [
        GoRoute(
          path: '/missing',
          builder: (_, _) =>
              const MissingRouteView(message: 'That lesson no longer exists.'),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.delegates,
        supportedLocales: const [Locale('en')],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('That lesson no longer exists.'), findsOneWidget);
  });
}
