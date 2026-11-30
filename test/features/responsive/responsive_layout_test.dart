import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tango/core/ui/responsive.dart';

void main() {
  group('Breakpoints', () {
    test('phone below 600', () => expect(Breakpoints.isPhone(400), isTrue));
    test('tablet 600-840', () => expect(Breakpoints.isTablet(700), isTrue));
    test(
      'desktop above 840',
      () => expect(Breakpoints.isDesktop(1000), isTrue),
    );
    test(
      'column count follows breakpoint',
      () => expect(Breakpoints.columns(1000), 4),
    );
  });

  testWidgets('responsive layout selects desktop builder', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 1000,
            child: ResponsiveLayout(
              phoneBuilder: (_, _) => const Text('phone'),
              desktopBuilder: (_, _) => const Text('desktop'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('desktop', skipOffstage: false), findsOneWidget);
  });

  testWidgets('responsive layout falls back to phone builder', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 400,
            child: ResponsiveLayout(
              phoneBuilder: (_, _) => const Text('phone'),
              tabletBuilder: (_, _) => const Text('tablet'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('phone', skipOffstage: false), findsOneWidget);
  });

  testWidgets('responsive grid renders children', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 400,
            child: ResponsiveGrid(children: [Text('A'), Text('B')]),
          ),
        ),
      ),
    );
    expect(find.text('A', skipOffstage: false), findsOneWidget);
    expect(find.text('B', skipOffstage: false), findsOneWidget);
  });

  testWidgets('responsive grid builder adapts columns to width', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    Widget build(double width) => MaterialApp(
      home: Center(
        child: SizedBox(
          width: width,
          height: 600,
          child: ResponsiveGrid.builder(
            itemCount: 3,
            itemBuilder: (_, index) => Text('item $index'),
          ),
        ),
      ),
    );

    await tester.pumpWidget(build(400));
    final phoneDelegate =
        tester.widget<GridView>(find.byType(GridView)).gridDelegate
            as SliverGridDelegateWithFixedCrossAxisCount;
    expect(phoneDelegate.crossAxisCount, 2);

    await tester.pumpWidget(build(1000));
    final desktopDelegate =
        tester.widget<GridView>(find.byType(GridView)).gridDelegate
            as SliverGridDelegateWithFixedCrossAxisCount;
    expect(desktopDelegate.crossAxisCount, 4);
  });
}
