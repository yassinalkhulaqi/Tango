import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/ui/app_error_widget.dart';

class _Throwing extends StatelessWidget {
  const _Throwing();

  @override
  Widget build(BuildContext context) {
    throw StateError('boom');
  }
}

void main() {
  testWidgets('replaces the default error box with a readable message', (
    tester,
  ) async {
    final original = ErrorWidget.builder;
    ErrorWidget.builder = (_) => const AppErrorWidget();
    try {
      await tester.pumpWidget(const MaterialApp(home: _Throwing()));
      expect(tester.takeException(), isA<StateError>());
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(
        find.text('This part of the screen could not be displayed.'),
        findsOneWidget,
      );
    } finally {
      ErrorWidget.builder = original;
    }
  });
}
