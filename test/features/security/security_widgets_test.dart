import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/ui/design_system.dart';
import 'package:tango/features/settings/domain/device_session.dart';

import '../../support/test_helpers.dart';

void main() {
  testWidgets('recovery codes require reveal before copy and save', (
    tester,
  ) async {
    final copied = <String>[];
    var saved = 0;
    await TestPump.page(
      tester,
      RecoveryCodeCard(
        codes: const ['111111', '222222'],
        copier: (text) async {
          copied.add(text);
        },
        onSaved: () => saved++,
      ),
    );

    expect(find.text('AAAA-BBBB'), findsNothing);
    await tester.tap(find.text('I saved these codes'));
    await tester.pump();
    expect(saved, 0);

    await tester.tap(find.text('Show codes'));
    await tester.pumpAndSettle();
    expect(find.text('111-111'), findsOneWidget);
    expect(find.text('222-222'), findsOneWidget);

    await tester.tap(find.text('Copy all codes'));
    await tester.pumpAndSettle();
    expect(copied, <String>['111111\n222222']);
    expect(find.text('Codes copied'), findsOneWidget);

    await tester.tap(find.text('I saved these codes'));
    await tester.pump();
    expect(saved, 1);
  });

  testWidgets('step-up dialog reports the selected method', (tester) async {
    final methods = <StepUpMethod>[];
    await TestPump.page(
      tester,
      StepUpDialog(
        title: 'Confirm',
        message: 'One more check',
        onMethodSelected: methods.add,
      ),
    );

    await tester.tap(find.text('Use an app code'));
    await tester.pump();
    await tester.tap(find.text('Use my password'));
    await tester.pump();

    expect(methods, [StepUpMethod.appCode, StepUpMethod.password]);
  });

  testWidgets('security banner exposes its action', (tester) async {
    var taps = 0;
    await TestPump.page(
      tester,
      const SecurityBanner(
        title: 'New sign-in detected',
        message: 'Review your devices',
        tone: SecurityTone.warning,
      ),
    );
    await TestPump.page(
      tester,
      SecurityBanner(
        title: 'New sign-in detected',
        message: 'Review your devices',
        tone: SecurityTone.warning,
        actionLabel: 'Review sessions',
        onAction: () => taps++,
      ),
    );

    await tester.tap(find.text('Review sessions'));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('trusted device tile labels the revoke action', (tester) async {
    var revoked = 0;
    await TestPump.page(
      tester,
      TrustedDeviceTile(
        session: const DeviceSession(
          id: 'remote',
          name: 'MacBook Pro',
          kind: DeviceKind.laptop,
          lastActive: '2h ago',
        ),
        onRevoke: () => revoked++,
      ),
    );

    expect(find.text('MacBook Pro'), findsOneWidget);
    expect(find.byTooltip('Remove access'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove access'));
    await tester.pump();
    expect(revoked, 1);
  });

  testWidgets('current device hides the revoke action', (tester) async {
    await TestPump.page(
      tester,
      const TrustedDeviceTile(
        session: DeviceSession(
          id: 'current',
          name: 'Pixel 9',
          kind: DeviceKind.phone,
          lastActive: 'now',
          current: true,
        ),
      ),
    );

    expect(find.text('This device'), findsOneWidget);
    expect(find.byTooltip('Remove access'), findsNothing);
  });

  testWidgets('status chip reflects the enabled state', (tester) async {
    await TestPump.page(tester, const SecurityStatusChip(enabled: true));
    expect(find.text('Enabled'), findsOneWidget);

    await TestPump.page(tester, const SecurityStatusChip(enabled: false));
    expect(find.text('Not enabled'), findsOneWidget);
  });
}
