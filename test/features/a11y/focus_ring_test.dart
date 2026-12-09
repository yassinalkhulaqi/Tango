import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/theme/app_focus.dart';

void main() {
  testWidgets('focus ring appears when the child gains keyboard focus', (
    tester,
  ) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FocusRing(
            focusNode: node,
            child: const SizedBox(width: 80, height: 40),
          ),
        ),
      ),
    );

    BoxDecoration decorationOf() =>
        tester
                .widget<AnimatedContainer>(find.byType(AnimatedContainer))
                .decoration!
            as BoxDecoration;
    expect(decorationOf().border!.top.color, Colors.transparent);

    node.requestFocus();
    await tester.pump();

    final focused = decorationOf();
    expect(focused.border!.top.color, AppFocus.ringColor);
    expect(focused.border!.top.width, AppFocus.ringWidth);
  });

  testWidgets('AppFocusTraversal keeps ordered traversal available', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AppFocusTraversal(
            child: Column(
              children: [Focus(child: SizedBox(width: 40, height: 40))],
            ),
          ),
        ),
      ),
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is FocusTraversalGroup &&
            widget.policy is OrderedTraversalPolicy,
      ),
      findsOneWidget,
    );
  });
}
