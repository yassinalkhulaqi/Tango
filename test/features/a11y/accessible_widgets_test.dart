import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tango/core/a11y/accessible_widgets.dart';
import 'package:tango/core/ui/design_system.dart';

void main() {
  group('A11y helpers', () {
    test(
      'icon button label',
      () => expect(A11y.iconButtonLabel('Delete', 'course'), 'Delete course'),
    );
    test('progress hint', () => expect(A11y.progressHint(3, 5), '3 of 5'));
    test('nav label', () => expect(A11y.navLabel('Home'), 'Go to Home'));
  });

  testWidgets('canonical barrel exports the accessible icon button', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AccessibleIconButton(
          icon: Icons.delete,
          label: 'Delete course',
          onPressed: () {},
        ),
      ),
    );
    expect(find.bySemanticsLabel('Delete course'), findsOneWidget);
  });

  testWidgets('accessible icon button meets the 48dp touch target', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AccessibleIconButton(
          icon: Icons.refresh,
          label: 'Refresh',
          onPressed: () {},
        ),
      ),
    );
    final box = tester.widget<ConstrainedBox>(
      find.ancestor(
        of: find.byType(IconButton),
        matching: find.byType(ConstrainedBox),
      ),
    );
    expect(box.constraints.minWidth, kMinTouchTarget);
    expect(box.constraints.minHeight, kMinTouchTarget);
  });

  testWidgets('progress announces value', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AccessibleProgress(value: 0.5, label: 'Course progress'),
      ),
    );
    expect(find.bySemanticsLabel('Course progress'), findsOneWidget);
  });
}
