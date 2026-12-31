import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/features/notifications/data/notifications_repository.dart';
import 'package:tango/features/notifications/presentation/pages/notification_preferences_page.dart';

import '../../support/notification_preferences_fakes.dart';

void main() {
  group('page', () {
    Widget harness(FakeNotificationsRepository repository) {
      return ProviderScope(
        overrides: [
          notificationsRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.delegates,
          supportedLocales: [Locale('en')],
          home: NotificationPreferencesPage(),
        ),
      );
    }

    testWidgets('renders the matrix and toggles a channel', (tester) async {
      final repository = FakeNotificationsRepository();
      await tester.pumpWidget(harness(repository));
      await tester.pumpAndSettle();

      expect(find.text('Notification types'), findsOneWidget);
      expect(find.text('Badges'), findsNothing);
      expect(find.text('Like'), findsOneWidget);
      expect(find.text('Quiet hours'), findsOneWidget);

      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();

      expect(
        repository.calls.any((call) => call.startsWith('update:')),
        isTrue,
      );
    });
  });
}
