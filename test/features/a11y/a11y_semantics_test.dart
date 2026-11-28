import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/features/a11y/presentation/widgets/accessible_widgets.dart';

void main() {
  testWidgets('icon-only buttons expose a semantic label and tooltip', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AccessibleIconButton(
            icon: Icons.refresh,
            label: 'Check for new badges',
            onPressed: () {},
          ),
        ),
      ),
    );

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'Check for new badges',
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Check for new badges'), findsOneWidget);
  });

  testWidgets('accessible progress announces its value', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AccessibleProgress(value: 0.5, label: 'Level progress'),
        ),
      ),
    );

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'Level progress' &&
            widget.properties.value == '50%',
      ),
      findsOneWidget,
    );
  });

  test('a11y helpers produce descriptive labels', () {
    expect(A11y.iconButtonLabel('Check', 'badges'), 'Check badges');
    expect(A11y.navLabel('Courses'), 'Go to Courses');
    expect(A11y.progressHint(3, 5), '3 of 5');
  });
}
