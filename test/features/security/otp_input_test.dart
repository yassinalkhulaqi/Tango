import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/ui/design_system.dart';

import '../../support/test_helpers.dart';

void main() {
  testWidgets('renders six fields and reports a completed code', (
    tester,
  ) async {
    final completed = <String>[];
    await TestPump.page(tester, OtpInput(onCompleted: completed.add));

    expect(find.byType(TextField), findsNWidgets(6));
    await tester.enterText(find.byType(TextField).first, '123456');
    await tester.pump();

    expect(completed, <String>['123456']);
  });

  testWidgets('normalizes Arabic-Indic digits before reporting', (
    tester,
  ) async {
    final completed = <String>[];
    await TestPump.page(tester, OtpInput(onCompleted: completed.add));

    await tester.enterText(find.byType(TextField).first, '١٢٣٤٥٦');
    await tester.pump();

    expect(completed, <String>['123456']);
  });

  testWidgets('a paste fills consecutive fields', (tester) async {
    final completed = <String>[];
    await TestPump.page(tester, OtpInput(onCompleted: completed.add));

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '123');
    await tester.pump();
    expect(completed, isEmpty);

    await tester.enterText(fields.at(3), '456');
    await tester.pump();
    expect(completed, <String>['123456']);
  });

  testWidgets('shows localized error text in a live region', (tester) async {
    await TestPump.page(
      tester,
      const OtpInput(onCompleted: _noop, errorText: 'That code is not valid.'),
    );

    expect(find.text('That code is not valid.'), findsOneWidget);
  });

  testWidgets('mirrors field order in RTL', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: OtpInput(onCompleted: (_) {}),
          ),
        ),
      ),
    );

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(6));
    expect(
      tester.getCenter(fields.at(0)).dx,
      greaterThan(tester.getCenter(fields.at(5)).dx),
    );
  });

  test('controller accepts external values and clears them', () {
    final controller = OtpInputController();
    controller.fill('١٢-٣٤٥٦');
    expect(controller.value, '123456');
    expect(controller.isComplete, isTrue);

    controller.clear();
    expect(controller.value, isEmpty);
    expect(controller.isComplete, isFalse);
    controller.dispose();
  });
}

void _noop(String _) {}
