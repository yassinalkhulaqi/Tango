/// Renderer-agnostic lesson content blocks.
///
/// These mirror the versioned backend schema in
/// `backend/src/content/content-schema.ts`. Keeping the block set small and
/// explicit lets the lesson player render rich lessons without embedding
/// Markdown or executing author code.
sealed class ContentBlock {
  const ContentBlock();

  static const Set<String> knownTypes = {
    'heading',
    'paragraph',
    'list',
    'code',
    'callout',
    'divider',
  };

  factory ContentBlock.fromJson(Map<String, dynamic> json) {
    final type = json['type'];
    switch (type) {
      case 'heading':
        return HeadingBlock(
          text: '${json['text'] ?? ''}',
          level: (json['level'] as num?)?.toInt() ?? 2,
        );
      case 'list':
        final rawItems = json['items'];
        return ListBlock(
          ordered: json['ordered'] == true,
          items: rawItems is List
              ? rawItems.map((item) => '$item').toList(growable: false)
              : const <String>[],
        );
      case 'code':
        return CodeBlock(
          language: '${json['language'] ?? 'text'}',
          code: '${json['code'] ?? ''}',
          caption: json['caption'] as String?,
          runnable: json['runnable'] == true,
        );
      case 'callout':
        return CalloutBlock(
          variant: CalloutVariant.parse('${json['variant'] ?? 'note'}'),
          title: json['title'] as String?,
          text: '${json['text'] ?? ''}',
        );
      case 'divider':
        return const DividerBlock();
      case 'paragraph':
      default:
        // Unknown/legacy blocks degrade to a paragraph rather than crashing
        // the whole lesson.
        return ParagraphBlock(text: '${json['text'] ?? ''}');
    }
  }

  static List<ContentBlock> listFromJson(Object? raw) {
    if (raw is! List) return const <ContentBlock>[];
    return raw
        .whereType<Map>()
        .map((item) => ContentBlock.fromJson(Map<String, dynamic>.from(item)))
        .where((block) => block is! ParagraphBlock || block.text.isNotEmpty)
        .toList(growable: false);
  }
}

class HeadingBlock extends ContentBlock {
  final String text;
  final int level;
  const HeadingBlock({required this.text, this.level = 2});
}

class ParagraphBlock extends ContentBlock {
  final String text;
  const ParagraphBlock({required this.text});
}

class ListBlock extends ContentBlock {
  final bool ordered;
  final List<String> items;
  const ListBlock({required this.items, this.ordered = false});
}

class CodeBlock extends ContentBlock {
  final String language;
  final String code;
  final String? caption;
  final bool runnable;
  const CodeBlock({
    required this.language,
    required this.code,
    this.caption,
    this.runnable = false,
  });
}

enum CalloutVariant {
  tip,
  note,
  warning,
  mistake;

  static CalloutVariant parse(String value) {
    switch (value) {
      case 'tip':
        return CalloutVariant.tip;
      case 'warning':
        return CalloutVariant.warning;
      case 'mistake':
        return CalloutVariant.mistake;
      case 'note':
      default:
        return CalloutVariant.note;
    }
  }
}

class CalloutBlock extends ContentBlock {
  final CalloutVariant variant;
  final String? title;
  final String text;
  const CalloutBlock({required this.variant, required this.text, this.title});
}

class DividerBlock extends ContentBlock {
  const DividerBlock();
}
