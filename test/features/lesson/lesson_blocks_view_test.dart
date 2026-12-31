import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/features/lesson_interactive/domain/content_block.dart';
import 'package:tango/features/lesson_interactive/presentation/widgets/lesson_blocks_view.dart';

Widget _app(List<ContentBlock> blocks) {
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.delegates,
    supportedLocales: AppLocale.supportedLocales,
    home: Scaffold(body: LessonBlocksView(blocks: blocks)),
  );
}

void main() {
  testWidgets('renders every block kind without overflow', (tester) async {
    await tester.pumpWidget(
      _app(const [
        HeadingBlock(text: 'A heading'),
        ParagraphBlock(text: 'A paragraph with enough text.'),
        ListBlock(items: ['one', 'two'], ordered: true),
        CodeBlock(language: 'dart', code: 'void main() {}', caption: 'Example'),
        CalloutBlock(
          variant: CalloutVariant.mistake,
          title: 'Careful',
          text: 'This is a common mistake.',
        ),
        DividerBlock(),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('A heading'), findsOneWidget);
    expect(find.text('A paragraph with enough text.'), findsOneWidget);
    expect(find.text('one'), findsOneWidget);
    expect(find.text('two'), findsOneWidget);
    expect(find.text('void main() {}'), findsOneWidget);
    expect(find.text('Example'), findsOneWidget);
    expect(find.text('Careful'), findsOneWidget);
    expect(find.text('This is a common mistake.'), findsOneWidget);
  });

  testWidgets('unknown block JSON degrades to a paragraph', (tester) async {
    final blocks = ContentBlock.listFromJson(const [
      {'type': 'mystery', 'text': 'fallback text'},
    ]);
    expect(blocks.single, isA<ParagraphBlock>());
    expect((blocks.single as ParagraphBlock).text, 'fallback text');
  });

  test('listFromJson tolerates malformed entries', () {
    final blocks = ContentBlock.listFromJson(const [
      'not-a-map',
      {'type': 'paragraph'}, // empty text filtered out
      {'type': 'paragraph', 'text': 'kept'},
    ]);
    expect(blocks, hasLength(1));
    expect((blocks.single as ParagraphBlock).text, 'kept');
  });
}
