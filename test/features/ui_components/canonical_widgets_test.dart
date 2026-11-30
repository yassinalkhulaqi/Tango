import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tango/core/ui/design_system.dart';
import '../../support/test_helpers.dart';

void main() {
  group('canonical UI barrel', () {
    testWidgets(
      'PremiumButton renders its label and is tappable when enabled',
      (tester) async {
        var taps = 0;
        await TestPump.page(
          tester,
          PremiumButton(text: 'Continue', onPressed: () => taps++),
        );

        expect(find.text('Continue'), findsOneWidget);
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(taps, 1);
      },
    );

    testWidgets(
      'PremiumButton shows a spinner and ignores taps while loading',
      (tester) async {
        var taps = 0;
        await TestPump.page(
          tester,
          PremiumButton(
            text: 'Continue',
            isLoading: true,
            onPressed: () => taps++,
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await tester.tap(find.byType(InkWell));
        await tester.pump();
        expect(taps, 0);
      },
    );

    testWidgets('AuthTextField renders label and hint and forwards changes', (
      tester,
    ) async {
      final changes = <String>[];
      await TestPump.page(
        tester,
        AuthTextField(
          label: 'Email',
          hint: 'you@example.com',
          prefixIcon: Icons.mail_outline_rounded,
          onChanged: changes.add,
        ),
      );

      expect(find.text('Email'), findsOneWidget);
      expect(find.text('you@example.com'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'dev@tango.io');
      expect(changes, ['dev@tango.io']);
    });

    testWidgets('PasswordField obscures by default and toggles on tap', (
      tester,
    ) async {
      final controller = TextEditingController();
      var obscure = true;
      await TestPump.page(
        tester,
        StatefulBuilder(
          builder: (context, setState) => PasswordField(
            controller: controller,
            label: 'Password',
            obscureText: obscure,
            onToggle: () => setState(() => obscure = !obscure),
          ),
        ),
      );

      expect(find.byIcon(Icons.visibility_off_rounded), findsOneWidget);
      await tester.tap(find.byType(GestureDetector));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.visibility_rounded), findsOneWidget);
    });

    testWidgets('AuthButton invokes its callback', (tester) async {
      var taps = 0;
      await TestPump.page(
        tester,
        AuthButton(text: 'Sign in', onPressed: () => taps++),
      );

      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(taps, 1);
    });

    testWidgets('SocialButton renders text and icon', (tester) async {
      await TestPump.page(
        tester,
        const SocialButton(text: 'Continue with GitHub', icon: Icons.code),
      );

      expect(find.text('Continue with GitHub'), findsOneWidget);
      expect(find.byIcon(Icons.code), findsOneWidget);
    });

    testWidgets('GlassCard renders its child', (tester) async {
      await TestPump.page(
        tester,
        const GlassCard(child: Text('glass content')),
      );
      expect(find.text('glass content'), findsOneWidget);
    });

    testWidgets('AppLoadingView shows its message', (tester) async {
      await TestPump.page(tester, const AppLoadingView(message: 'Loading'));
      expect(find.text('Loading'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('AppEmptyView exposes its action', (tester) async {
      var taps = 0;
      await TestPump.page(
        tester,
        AppEmptyView(
          title: 'Nothing here',
          message: 'Try again later',
          actionLabel: 'Retry',
          onAction: () => taps++,
        ),
      );

      expect(find.text('Nothing here'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(taps, 1);
    });

    testWidgets('AppErrorView exposes a localized retry action', (
      tester,
    ) async {
      var taps = 0;
      await TestPump.page(
        tester,
        AppErrorView(message: 'Offline', onRetry: () => taps++),
      );

      expect(find.text('Offline'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();
      expect(taps, 1);
    });
  });
}
