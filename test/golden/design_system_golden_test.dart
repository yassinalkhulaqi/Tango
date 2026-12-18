import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tango/core/ui/design_system.dart';

void main() {
  Future<void> pumpGolden(WidgetTester tester, Widget child) async {
    await tester.binding.setSurfaceSize(const Size(400, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(400, 320),
          disableAnimations: true,
        ),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(width: 360, height: 280, child: child),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('PremiumButton golden', (tester) async {
    await pumpGolden(
      tester,
      const Center(child: PremiumButton(text: 'Continue', onPressed: null)),
    );
    await expectLater(
      find.byType(PremiumButton),
      matchesGoldenFile('goldens/premium_button.png'),
    );
  });

  testWidgets('GlassCard golden', (tester) async {
    await pumpGolden(
      tester,
      const GlassCard(
        enableBlur: false,
        child: Center(child: Text('Glass content')),
      ),
    );
    await expectLater(
      find.byType(GlassCard),
      matchesGoldenFile('goldens/glass_card.png'),
    );
  });

  testWidgets('AppEmptyView golden', (tester) async {
    await pumpGolden(
      tester,
      const AppEmptyView(title: 'Nothing here', message: 'Check back later'),
    );
    await expectLater(
      find.byType(AppEmptyView),
      matchesGoldenFile('goldens/app_empty_view.png'),
    );
  });

  testWidgets('RTL layout golden', (tester) async {
    await pumpGolden(
      tester,
      Directionality(
        textDirection: TextDirection.rtl,
        child: GlassCard(
          enableBlur: false,
          child: Row(
            children: [
              Container(width: 24, height: 24, color: Colors.blue),
              const SizedBox(width: 8),
              const Expanded(child: Text('Course progress')),
              Container(width: 24, height: 24, color: Colors.green),
            ],
          ),
        ),
      ),
    );
    await expectLater(
      find.byType(GlassCard),
      matchesGoldenFile('goldens/rtl_layout.png'),
    );
  });
}
