import 'package:flutter_riverpod/misc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/features/authentication/data/mfa_repository.dart';
import 'package:tango/features/authentication/presentation/controllers/mfa_controller.dart';
import 'package:tango/features/authentication/presentation/pages/mfa_setup_page.dart';
import 'package:tango/features/authentication/presentation/pages/recovery_codes_page.dart';
import 'package:tango/features/authentication/presentation/pages/step_up_page.dart';
import 'package:tango/features/authentication/presentation/pages/verify_2fa_page.dart';
import 'package:tango/features/settings/data/security_repository.dart';
import 'package:tango/features/settings/presentation/pages/security_settings_page.dart';
import 'package:tango/features/settings/presentation/pages/trusted_devices_page.dart';

import '../../support/security_fakes.dart';

Widget _withProviders(Widget child, {List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(home: child),
  );
}

void main() {
  testWidgets('verify page shows six fields and validates locally', (
    tester,
  ) async {
    final gateway = FakeMfaGateway();
    await tester.pumpWidget(
      _withProviders(
        const Verify2faPage(),
        overrides: [mfaGatewayProvider.overrideWithValue(gateway)],
      ),
    );

    expect(
      find.text('Enter the 6-digit code from your authenticator app.'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNWidgets(6));
    expect(gateway.calls, isEmpty);

    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(find.text('That code is not valid. Try again.'), findsOneWidget);
    expect(gateway.calls, isEmpty);
  });

  testWidgets('verify page switches to a recovery code field', (tester) async {
    await tester.pumpWidget(
      _withProviders(
        const Verify2faPage(),
        overrides: [mfaGatewayProvider.overrideWithValue(FakeMfaGateway())],
      ),
    );

    await tester.tap(find.text('Use a recovery code'));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Enter one of your saved recovery codes'), findsOneWidget);
  });

  testWidgets('setup page loads an enrollment asynchronously', (tester) async {
    final gateway = FakeMfaGateway();
    await tester.pumpWidget(
      _withProviders(
        const MfaSetupPage(),
        overrides: [mfaGatewayProvider.overrideWithValue(gateway)],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Setup key'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(6));
    expect(gateway.calls, contains('beginEnrollment'));
  });

  testWidgets('recovery page renders seeded one-time codes', (tester) async {
    await tester.pumpWidget(
      _withProviders(
        const RecoveryCodesPage(),
        overrides: [
          mfaControllerProvider.overrideWith(
            (ref) => SeededMfaController(
              FakeMfaGateway(),
              enrollment: testEnrollment(),
              enabled: true,
            ),
          ),
        ],
      ),
    );

    await tester.tap(find.text('Show codes'));
    await tester.pumpAndSettle();

    expect(find.text('111-111'), findsOneWidget);
    expect(find.text('222-222'), findsOneWidget);
    expect(find.text('333-333'), findsOneWidget);
  });

  testWidgets('security centre lists every protection surface', (tester) async {
    await tester.pumpWidget(
      _withProviders(
        const SecuritySettingsPage(),
        overrides: [mfaGatewayProvider.overrideWithValue(FakeMfaGateway())],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Security'), findsWidgets);
    expect(find.text('Two-factor authentication'), findsOneWidget);
    expect(find.text('Recovery codes'), findsOneWidget);
    expect(find.text('Trusted devices'), findsWidgets);
    expect(find.text('Choose a new password'), findsWidgets);
    expect(find.text('Export my data'), findsOneWidget);
    expect(find.text('Delete account'), findsOneWidget);
  });

  testWidgets('trusted devices page loads sessions from the repository', (
    tester,
  ) async {
    await tester.pumpWidget(
      _withProviders(
        const TrustedDevicesPage(),
        overrides: [
          securityRepositoryProvider.overrideWithValue(
            FakeSecurityRepository(),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Phone'), findsOneWidget);
    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('Sign out everywhere'), findsOneWidget);
    expect(find.text('This device'), findsOneWidget);
  });

  testWidgets('step-up page reveals a password field on selection', (
    tester,
  ) async {
    await tester.pumpWidget(
      _withProviders(
        const StepUpPage(),
        overrides: [mfaGatewayProvider.overrideWithValue(FakeMfaGateway())],
      ),
    );

    await tester.tap(find.text('Use my password'));
    await tester.pumpAndSettle();

    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Use an app code'), findsNothing);
  });
}
