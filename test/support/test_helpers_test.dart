import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'test_helpers.dart';

void main() {
  testWidgets('TestPump.page renders widget', (tester) async {
    await TestPump.page(tester, const Text('Hello'));
    expect(find.text('Hello'), findsOneWidget);
  });

  testWidgets('TestPump.sized renders in given size', (tester) async {
    await TestPump.sized(tester, const Text('Sized'));
    expect(find.text('Sized'), findsOneWidget);
  });

  testWidgets('TestMatchers helpers match finders', (tester) async {
    await TestPump.page(tester, const Column(children: [Text('x'), Text('y')]));
    expect(find.text('x'), TestMatchers.rendersText('x'));
    expect(find.byType(Text), TestMatchers.rendersN(2));
  });
}
