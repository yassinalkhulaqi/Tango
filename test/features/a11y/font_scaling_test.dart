import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/theme/app_colors.dart';
import 'package:tango/features/courses/domain/course_model.dart';
import 'package:tango/features/courses/presentation/widgets/course_card.dart';
import 'package:tango/features/leaderboard/domain/leaderboard_model.dart';
import 'package:tango/features/leaderboard/presentation/widgets/leaderboard_row.dart';
import 'package:tango/features/ui_components/widgets/otp_input.dart';
import 'package:tango/features/ui_components/widgets/premium_button.dart';
import 'package:tango/features/ui_components/widgets/security_banner.dart';

/// Pumps [child] at a given text scale and fails on layout overflow.
Future<void> pumpScaled(
  WidgetTester tester,
  Widget child,
  double scale, {
  double width = 360,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.delegates,
      supportedLocales: const [Locale('en')],
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 800),
          textScaler: TextScaler.linear(scale),
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: Center(child: child),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(
    tester.takeException(),
    isNull,
    reason: 'overflow at text scale $scale',
  );
}

void main() {
  const course = Course(
    id: 'c1',
    title: 'Master Flutter Layouts',
    subtitle: 'Build responsive interfaces',
    category: 'Flutter',
    thumbnail: '',
    lessonCount: 12,
  );
  const entry = LeaderboardEntry(
    id: 'u1',
    name: 'A very long learner display name',
    avatar: '',
    level: 7,
    xp: 12345,
    rank: 2,
  );

  final cases = <String, Widget>{
    'premium button': PremiumButton(
      text: 'Continue learning',
      onPressed: () {},
    ),
    'security banner': SecurityBanner(
      title: 'Security tip',
      message: 'Never share your verification code with anyone.',
      actionLabel: 'Review',
      onAction: () {},
    ),
    'course card': CourseCard(course: course, onTap: () {}),
    'leaderboard row': const LeaderboardRow(entry: entry),
    'otp input': OtpInput(onCompleted: (_) {}),
  };

  for (final scale in [1.0, 1.5, 2.0]) {
    for (final entry in cases.entries) {
      testWidgets('${entry.key} survives text scale $scale', (tester) async {
        await pumpScaled(tester, entry.value, scale);
      });
    }
  }

  testWidgets('primary button keeps its semantic label at 2x', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpScaled(
      tester,
      PremiumButton(
        text: 'Continue',
        semanticLabel: 'Continue to the next lesson',
        onPressed: () {},
      ),
      2.0,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'Continue to the next lesson',
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
