import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tango/core/localization/mirrored_widgets.dart';

Widget _wrap(TextDirection direction, Widget child) => MaterialApp(
  home: Directionality(textDirection: direction, child: child),
);

void main() {
  group('MirroredPadding', () {
    testWidgets('maps start to left in LTR', (tester) async {
      late double left;
      late double right;
      await tester.pumpWidget(
        _wrap(
          TextDirection.ltr,
          MirroredPadding(
            start: 16,
            child: Builder(
              builder: (context) {
                final p =
                    context.findAncestorWidgetOfExactType<Padding>()!.padding
                        as EdgeInsets;
                left = p.left;
                right = p.right;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      expect(left, 16);
      expect(right, 0);
    });

    testWidgets('maps start to right in RTL', (tester) async {
      double? right;
      await tester.pumpWidget(
        _wrap(
          TextDirection.rtl,
          MirroredPadding(
            start: 16,
            child: Builder(
              builder: (context) {
                right =
                    (context.findAncestorWidgetOfExactType<Padding>()!.padding
                            as EdgeInsets)
                        .right;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      expect(right, 16);
    });
  });

  group('MirroredRow', () {
    testWidgets('keeps order in LTR', (tester) async {
      await tester.pumpWidget(
        _wrap(
          TextDirection.ltr,
          MirroredRow(children: const [Text('A'), Text('B')]),
        ),
      );
      expect(tester.widget<Text>(find.text('A')).data, 'A');
    });

    testWidgets('reverses order in RTL', (tester) async {
      await tester.pumpWidget(
        _wrap(
          TextDirection.rtl,
          MirroredRow(children: const [Text('A'), Text('B')]),
        ),
      );
      final row = tester.widget<Row>(find.byType(Row));
      expect((row.children[0] as Text).data, 'B');
    });
  });

  group('MirroredIcon', () {
    testWidgets('flips in RTL', (tester) async {
      await tester.pumpWidget(
        _wrap(TextDirection.rtl, const MirroredIcon(Icons.arrow_back)),
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Transform &&
              widget.transform.storage[0] == -1.0 &&
              widget.child is Icon &&
              (widget.child as Icon).icon == Icons.arrow_back,
        ),
        findsOneWidget,
      );
    });

    testWidgets('does not flip when disabled', (tester) async {
      await tester.pumpWidget(
        _wrap(
          TextDirection.rtl,
          const MirroredIcon(Icons.arrow_back, flipInRtl: false),
        ),
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Transform &&
              widget.transform.storage[0] == -1.0 &&
              widget.child is Icon &&
              (widget.child as Icon).icon == Icons.arrow_back,
        ),
        findsNothing,
      );
    });
  });

  group('MirroredAccentCard', () {
    testWidgets('renders in RTL', (tester) async {
      await tester.pumpWidget(
        _wrap(
          TextDirection.rtl,
          MirroredAccentCard(accent: Colors.blue, child: const Text('card')),
        ),
      );
      expect(find.text('card'), findsOneWidget);
    });
  });

  group('MirroredNavRow', () {
    testWidgets('follows ambient direction', (tester) async {
      await tester.pumpWidget(
        _wrap(
          TextDirection.rtl,
          const MirroredNavRow(children: [Text('first'), Text('last')]),
        ),
      );
      final row = tester.widget<Row>(find.byType(Row));
      expect(row.textDirection, TextDirection.rtl);
    });
  });

  group('MirroredBottomSheet', () {
    testWidgets('mirrors logical padding in RTL', (tester) async {
      late EdgeInsets padding;
      await tester.pumpWidget(
        _wrap(
          TextDirection.rtl,
          MirroredBottomSheet(
            padding: const EdgeInsets.only(left: 8, right: 24),
            child: Builder(
              builder: (context) {
                padding =
                    context.findAncestorWidgetOfExactType<Padding>()!.padding
                        as EdgeInsets;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      expect(padding.left, 24);
      expect(padding.right, 8);
    });
  });
}
