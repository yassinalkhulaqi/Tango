import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tango/core/ui/design_system.dart';
import '../../support/test_helpers.dart';

void main() {
  AsyncView<List<String>> buildView(
    AsyncValue<List<String>> value, {
    void Function()? onRetry,
  }) {
    return AsyncView<List<String>>(
      value: value,
      loadingMessage: 'Loading ranks',
      errorMessage: 'No connection',
      emptyTitle: 'Nothing yet',
      emptyMessage: 'Check back later',
      onRetry: onRetry,
      isEmpty: (items) => items.isEmpty,
      builder: (items) => Text('items:${items.length}'),
    );
  }

  group('AsyncView (single async-state contract)', () {
    testWidgets('renders the canonical loading view', (tester) async {
      await TestPump.page(tester, buildView(const AsyncValue.loading()));
      expect(find.text('Loading ranks'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('renders the canonical error view and forwards retry', (
      tester,
    ) async {
      var retries = 0;
      await TestPump.page(
        tester,
        buildView(
          AsyncValue.error(StateError('offline'), StackTrace.empty),
          onRetry: () => retries++,
        ),
      );

      expect(find.text('No connection'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();
      expect(retries, 1);
    });

    testWidgets('renders the canonical empty view for empty data', (
      tester,
    ) async {
      await TestPump.page(tester, buildView(const AsyncValue.data([])));
      expect(find.text('Nothing yet'), findsOneWidget);
      expect(find.text('Check back later'), findsOneWidget);
    });

    testWidgets('renders the data builder for non-empty data', (tester) async {
      await TestPump.page(tester, buildView(const AsyncValue.data(['a', 'b'])));
      expect(find.text('items:2'), findsOneWidget);
      expect(find.text('Nothing yet'), findsNothing);
    });

    testWidgets('applies a custom empty predicate when provided', (
      tester,
    ) async {
      await TestPump.page(
        tester,
        AsyncView<int>(
          value: const AsyncValue.data(0),
          loadingMessage: 'Loading',
          errorMessage: 'Error',
          emptyTitle: 'Zero is empty',
          emptyMessage: 'Try another value',
          isEmpty: (value) => value == 0,
          builder: (value) => Text('value:$value'),
        ),
      );
      expect(find.text('Zero is empty'), findsOneWidget);
    });
  });
}
