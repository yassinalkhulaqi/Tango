import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tango/core/ui/design_system.dart';
import '../../support/test_helpers.dart';

void main() {
  Future<void> pumpWithReducedMotion(WidgetTester tester, Widget child) {
    return tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(body: child),
        ),
      ),
    );
  }

  group('canonical motion tokens', () {
    testWidgets('PressScale forwards taps', (tester) async {
      var taps = 0;
      await TestPump.page(
        tester,
        PressScale(onTap: () => taps++, child: const Text('press me')),
      );

      await tester.tap(find.text('press me'));
      await tester.pumpAndSettle();
      expect(taps, 1);
    });

    testWidgets('PressScale skips scaling when animations are disabled', (
      tester,
    ) async {
      await pumpWithReducedMotion(
        tester,
        const PressScale(child: Text('static content')),
      );

      expect(find.text('static content'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(PressScale),
          matching: find.byType(AnimatedBuilder),
        ),
        findsNothing,
      );
    });

    testWidgets('PressScale applies a transform when motion is allowed', (
      tester,
    ) async {
      await TestPump.page(
        tester,
        const PressScale(child: Text('animated content')),
      );
      expect(
        find.descendant(
          of: find.byType(PressScale),
          matching: find.byType(Transform),
        ),
        findsOneWidget,
      );
    });

    testWidgets('StaggerIn reveals its child', (tester) async {
      await TestPump.page(
        tester,
        const StaggerIn(index: 2, child: Text('staggered')),
      );
      await tester.pumpAndSettle();
      expect(find.text('staggered'), findsOneWidget);
    });

    testWidgets('StaggerIn ignores transitions when motion is disabled', (
      tester,
    ) async {
      await pumpWithReducedMotion(
        tester,
        const StaggerIn(child: Text('immediate')),
      );

      expect(find.text('immediate'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(StaggerIn),
          matching: find.byType(FadeTransition),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(StaggerIn),
          matching: find.byType(SlideTransition),
        ),
        findsNothing,
      );
    });

    testWidgets(
      'AuthButton remains tappable through the canonical PressScale',
      (tester) async {
        var taps = 0;
        await TestPump.page(
          tester,
          AuthButton(text: 'Continue', onPressed: () => taps++),
        );

        expect(find.byType(PressScale), findsOneWidget);
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(taps, 1);
      },
    );
  });
}
