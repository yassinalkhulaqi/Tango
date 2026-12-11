import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/features/lesson_interactive/domain/lesson_models.dart';
import 'package:tango/features/lesson_interactive/presentation/widgets/lesson_diff_widget.dart';

Widget _app(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.delegates,
    supportedLocales: AppLocale.supportedLocales,
    home: Scaffold(body: child),
  );
}

Future<void> _pumpWidget(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
}

const _diff = CodeDiff(
  originalCode: 'a\nb\nc',
  modifiedCode: 'a\nB\nc\nd',
  changes: [
    DiffChange(
      lineNumber: 10,
      originalLine: 'a',
      modifiedLine: 'a',
      type: DiffType.unchanged,
    ),
    DiffChange(
      lineNumber: 20,
      originalLine: 'b',
      modifiedLine: 'B',
      type: DiffType.changed,
    ),
    DiffChange(
      lineNumber: 30,
      originalLine: 'c',
      modifiedLine: '',
      type: DiffType.removed,
    ),
    DiffChange(
      lineNumber: 40,
      originalLine: '',
      modifiedLine: 'd',
      type: DiffType.added,
    ),
  ],
  hasDifferences: true,
);

void main() {
  group('LessonDiffWidget', () {
    testWidgets('renders both panels with the localized headers', (
      tester,
    ) async {
      await _pumpWidget(
        tester,
        _app(const SizedBox(height: 600, child: LessonDiffWidget(diff: _diff))),
      );

      expect(find.text('Original'), findsNWidgets(2));
      expect(find.text('Modified'), findsNWidgets(2));
      expect(find.text('Changes Summary'), findsOneWidget);
      expect(find.text('Added'), findsOneWidget);
      expect(find.text('Removed'), findsOneWidget);
      expect(find.text('Changed'), findsOneWidget);
    });

    testWidgets('renders unchanged, changed, removed and added lines', (
      tester,
    ) async {
      await _pumpWidget(
        tester,
        _app(const SizedBox(height: 600, child: LessonDiffWidget(diff: _diff))),
      );

      expect(find.text('a'), findsNWidgets(2));
      expect(find.text('- b'), findsOneWidget);
      expect(find.text('+ B'), findsOneWidget);
      expect(find.text('- c'), findsOneWidget);
      expect(find.text('+ d'), findsOneWidget);
    });

    testWidgets('summarizes one change of each type', (tester) async {
      await _pumpWidget(
        tester,
        _app(const SizedBox(height: 600, child: LessonDiffWidget(diff: _diff))),
      );

      expect(find.text('1'), findsNWidgets(3));
    });

    testWidgets('renders an empty diff without crashing', (tester) async {
      await _pumpWidget(
        tester,
        _app(
          SizedBox(
            height: 600,
            child: LessonDiffWidget(diff: CodeDiff.empty()),
          ),
        ),
      );

      expect(find.text('Changes Summary'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('InlineDiffMarker', () {
    testWidgets('renders an icon for every diff type', (tester) async {
      await _pumpWidget(
        tester,
        _app(
          const Row(
            children: [
              InlineDiffMarker(type: DiffType.added),
              InlineDiffMarker(type: DiffType.removed),
              InlineDiffMarker(type: DiffType.changed),
              InlineDiffMarker(type: DiffType.unchanged),
            ],
          ),
        ),
      );

      expect(find.byIcon(Icons.add_circle_rounded), findsOneWidget);
      expect(find.byIcon(Icons.remove_circle_rounded), findsOneWidget);
      expect(find.byIcon(Icons.edit_rounded), findsOneWidget);
      expect(find.byIcon(Icons.circle), findsOneWidget);
    });
  });

  group('SideBySideDiff', () {
    testWidgets('renders original and modified columns line by line', (
      tester,
    ) async {
      await _pumpWidget(
        tester,
        _app(
          const SizedBox(
            height: 400,
            child: SideBySideDiff(
              originalCode: 'a\nb',
              modifiedCode: 'a\nc\nd',
            ),
          ),
        ),
      );

      expect(find.text('Original'), findsOneWidget);
      expect(find.text('Modified'), findsOneWidget);
      expect(find.text('a'), findsNWidgets(2));
      expect(find.text('b'), findsOneWidget);
      expect(find.text('c'), findsOneWidget);
      expect(find.text('d'), findsOneWidget);
      expect(find.text('3'), findsNWidgets(2));
    });
  });
}
