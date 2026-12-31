import '../domain/content_block.dart';
import '../domain/lesson_models.dart';

extension SectionTypeParser on SectionType {
  static SectionType from(String? value) {
    switch (value?.toLowerCase()) {
      case 'code':
        return SectionType.code;
      case 'interactive':
        return SectionType.interactive;
      case 'quiz':
        return SectionType.quiz;
      case 'challenge':
      case 'exercise':
        // Authored exercises are block-based (task + starter + solution) and
        // render through the content view until interactive exercise widgets
        // exist. Mapping to theory avoids the hard-coded challenge mock.
        return SectionType.theory;
      case 'summary':
        return SectionType.summary;
      case 'theory':
      default:
        return SectionType.theory;
    }
  }
}

class LessonDto {
  LessonDto._();

  static Lesson fromJson(Map<String, dynamic> json) {
    // 1) Legacy / rich-client shape: top-level sections + quizQuestions.
    var sections = <LessonSection>[];
    final rawSections = json['sections'];
    if (rawSections is List) {
      for (var i = 0; i < rawSections.length; i++) {
        final item = rawSections[i];
        if (item is! Map) continue;
        sections.add(_sectionFromFlatJson(Map<String, dynamic>.from(item), i));
      }
    }

    // 2) Backend canonical content document: { content: { sections: [...] } }
    //    or the older flat { content: { blocks: [...] } }.
    if (sections.isEmpty) {
      final content = json['content'];
      if (content is Map) {
        final contentMap = Map<String, dynamic>.from(content);
        final rawContentSections = contentMap['sections'];
        if (rawContentSections is List && rawContentSections.isNotEmpty) {
          for (var i = 0; i < rawContentSections.length; i++) {
            final item = rawContentSections[i];
            if (item is! Map) continue;
            sections.add(
              _sectionFromContent(Map<String, dynamic>.from(item), i),
            );
          }
        } else {
          final blocks = ContentBlock.listFromJson(contentMap['blocks']);
          if (blocks.isNotEmpty) {
            sections.add(
              LessonSection(
                id: 'content',
                title: '${json['title'] ?? 'Lesson'}',
                content: '',
                codeExample: '',
                explanation: '',
                type: SectionType.theory,
                order: 0,
                blocks: blocks,
              ),
            );
          }
        }
      }
    }

    // Content-driven lessons get a final completion step. Lessons supplied
    // with explicit sections (tests / bundled data) own their own summary.
    final fromContentDocument = sections.isNotEmpty && rawSections is! List;
    if (fromContentDocument &&
        !sections.any((s) => s.type == SectionType.summary)) {
      sections.add(
        LessonSection(
          id: 'completion',
          title: 'Summary',
          content: '',
          codeExample: '',
          explanation: '',
          type: SectionType.summary,
          order: sections.length,
        ),
      );
    }

    final questions = <LessonQuizQuestion>[];
    final rawQuiz = json['quizQuestions'] ?? json['quiz'] ?? json['questions'];
    if (rawQuiz is List) {
      for (var i = 0; i < rawQuiz.length; i++) {
        final item = rawQuiz[i];
        if (item is! Map) continue;
        final row = Map<String, dynamic>.from(item);
        final options = row['options'];
        questions.add(
          LessonQuizQuestion(
            id: '${row['id'] ?? 'q-$i'}',
            question: '${row['question'] ?? ''}',
            options: options is List
                ? options.map((option) => '$option').toList()
                : const <String>[],
            correctIndex: (row['correctIndex'] as num?)?.toInt() ?? 0,
            explanation: '${row['explanation'] ?? ''}',
            points: (row['points'] as num?)?.toInt() ?? 10,
          ),
        );
      }
    }

    return Lesson(
      id: '${json['id'] ?? json['slug'] ?? ''}',
      title: '${json['title'] ?? 'Untitled lesson'}',
      description: '${json['description'] ?? ''}',
      category: '${json['category'] ?? json['module']?['title'] ?? 'General'}',
      level: (json['level'] as num?)?.toInt() ?? 1,
      xpReward: (json['xpReward'] as num?)?.toInt() ?? 50,
      estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 5,
      sections: sections,
      quizQuestions: questions,
      isLocked: json['isLocked'] == true,
      isCompleted: json['isCompleted'] == true,
      metadata: json['metadata'] is Map
          ? Map<String, dynamic>.from(json['metadata'] as Map)
          : const <String, dynamic>{},
    );
  }

  static LessonSection _sectionFromFlatJson(
    Map<String, dynamic> row,
    int index,
  ) {
    return LessonSection(
      id: '${row['id'] ?? 'section-$index'}',
      title: '${row['title'] ?? ''}',
      content: '${row['content'] ?? ''}',
      codeExample: '${row['codeExample'] ?? row['code'] ?? ''}',
      explanation: '${row['explanation'] ?? ''}',
      type: SectionTypeParser.from('${row['type']}'),
      isCompleted: row['isCompleted'] == true,
      isLocked: row['isLocked'] == true,
      order: (row['order'] as num?)?.toInt() ?? index,
      metadata: row['metadata'] is Map
          ? Map<String, dynamic>.from(row['metadata'] as Map)
          : const <String, dynamic>{},
    );
  }

  static LessonSection _sectionFromContent(
    Map<String, dynamic> row,
    int index,
  ) {
    final blocks = ContentBlock.listFromJson(row['blocks']);
    final paragraphs = blocks
        .whereType<ParagraphBlock>()
        .map((block) => block.text)
        .where((text) => text.isNotEmpty)
        .join('\n\n');
    String firstCode = '';
    for (final block in blocks) {
      if (block is CodeBlock && block.code.trim().isNotEmpty) {
        firstCode = block.code;
        break;
      }
    }
    final callouts = blocks
        .whereType<CalloutBlock>()
        .map((block) => block.text)
        .where((text) => text.isNotEmpty)
        .join('\n');

    return LessonSection(
      id: '${row['id'] ?? 'section-$index'}',
      title: '${row['title'] ?? ''}',
      // Flat fallbacks keep non-block consumers working; the player renders
      // [blocks] preferentially so content is not shown twice.
      content: paragraphs,
      codeExample: firstCode,
      explanation: callouts,
      type: SectionTypeParser.from('${row['type']}'),
      order: index,
      blocks: blocks,
    );
  }
}
