import 'package:flutter_test/flutter_test.dart';
import 'package:tango/features/lesson_interactive/domain/lesson_controller.dart';
import '../../support/lesson_fixtures.dart';
import 'package:tango/features/lesson_interactive/domain/lesson_models.dart';

LessonSection _section(
  String id,
  SectionType type, {
  String code = '',
  String content = 'content',
  String explanation = '',
}) {
  return LessonSection(
    id: id,
    title: 'Section $id',
    content: content,
    codeExample: code,
    explanation: explanation,
    type: type,
    order: 1,
  );
}

LessonQuizQuestion _question(String id, int correctIndex) {
  return LessonQuizQuestion(
    id: id,
    question: 'Question $id?',
    options: const ['a', 'b', 'c'],
    correctIndex: correctIndex,
    explanation: 'Because $id',
    points: 10,
  );
}

Lesson _lesson({
  List<LessonSection>? sections,
  List<LessonQuizQuestion>? questions,
  int xpReward = 50,
}) {
  return Lesson(
    id: 'lesson-1',
    title: 'Lesson One',
    description: 'A lesson',
    category: 'Flutter',
    level: 1,
    xpReward: xpReward,
    estimatedMinutes: 10,
    sections:
        sections ??
        [
          _section('theory', SectionType.theory, code: 'print("a");'),
          _section('code', SectionType.code, code: 'print("b");'),
          _section('quiz', SectionType.quiz),
        ],
    quizQuestions: questions ?? [_question('q1', 1), _question('q2', 2)],
  );
}

LessonProgress _progress({Map<String, bool> completion = const {}}) {
  return LessonProgress(
    lessonId: 'lesson-1',
    currentSectionIndex: 0,
    sectionCompletion: completion,
  );
}

LessonController _controller({Lesson? lesson, LessonProgress? progress}) {
  return LessonController(
    lesson: lesson ?? _lesson(),
    progress: progress ?? _progress(),
  );
}

void main() {
  group('initial state', () {
    test('starts on the first section with its code example', () {
      final controller = _controller();
      addTearDown(controller.dispose);

      expect(controller.currentSectionIndex, 0);
      expect(controller.currentSection.id, 'theory');
      expect(controller.currentCode, 'print("a");');
      expect(controller.selectedQuizAnswer, isNull);
      expect(controller.showQuizResult, isFalse);
      expect(controller.attempts, 0);
    });

    test('computes section and quiz progress fractions', () {
      final controller = _controller();
      addTearDown(controller.dispose);

      expect(controller.sectionProgress, closeTo(1 / 3, 1e-9));
      expect(controller.quizProgress, closeTo(1 / 2, 1e-9));
      expect(controller.isLastSection, isFalse);
      expect(controller.isLastQuizQuestion, isFalse);
    });

    test('counts completed sections from progress', () {
      final controller = _controller(
        progress: _progress(completion: {'theory': true, 'code': false}),
      );
      addTearDown(controller.dispose);

      expect(controller.completedSections, 1);
      expect(controller.sectionCompleted, isTrue);
    });
  });

  group('section navigation', () {
    test('nextSection advances and loads the section code', () {
      final controller = _controller();
      addTearDown(controller.dispose);

      controller.nextSection();

      expect(controller.currentSectionIndex, 1);
      expect(controller.currentSection.id, 'code');
      expect(controller.currentCode, 'print("b");');
      // Advancing records the section the learner just read.
      expect(controller.progress.sectionCompletion['theory'], isTrue);
    });

    test('previousSection goes back and stops at the first section', () {
      final controller = _controller();
      addTearDown(controller.dispose);

      controller.previousSection();
      expect(controller.currentSectionIndex, 0);

      controller.nextSection();
      controller.previousSection();
      expect(controller.currentSectionIndex, 0);
    });

    test('setSection ignores out-of-range indexes', () {
      final controller = _controller();
      addTearDown(controller.dispose);

      controller.setSection(-1);
      controller.setSection(99);

      expect(controller.currentSectionIndex, 0);
    });

    test('setSection resets per-section quiz and output state', () {
      final controller = _controller();
      addTearDown(controller.dispose);

      controller.setCode('edited');
      controller.runCode();
      controller.setSection(2);

      expect(controller.currentCode, '');
      expect(controller.selectedQuizAnswer, isNull);
      expect(controller.showQuizResult, isFalse);
      expect(controller.codeOutput, '');
    });
  });

  group('completion', () {
    test('markSectionCompleted records the section and advances progress', () {
      final controller = _controller();
      addTearDown(controller.dispose);

      controller.markSectionCompleted();

      expect(controller.progress.sectionCompletion['theory'], isTrue);
      expect(controller.progress.currentSectionIndex, 1);
      expect(controller.attempts, 1);
    });

    test('markSectionCompleted keeps the index on the last section', () {
      final controller = _controller();
      addTearDown(controller.dispose);

      controller.setSection(2);
      controller.markSectionCompleted();

      expect(controller.progress.currentSectionIndex, 2);
    });

    test('markLessonComplete finishes after the simulated delay', () async {
      final controller = _controller(lesson: _lesson(xpReward: 75));
      addTearDown(controller.dispose);

      controller.markLessonComplete();
      expect(controller.isMarkingComplete, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 1100));

      expect(controller.isMarkingComplete, isFalse);
      expect(controller.progress.isCompleted, isTrue);
      expect(controller.progress.xpEarned, 75);
      expect(controller.progress.completedAt, isNotNull);
    });

    test('resetProgress clears every piece of state', () {
      final controller = _controller(
        progress: _progress(completion: {'theory': true}),
      );
      addTearDown(controller.dispose);

      controller.setSection(2);
      controller.selectQuizAnswer(1);
      controller.setCode('changed');
      controller.useHint('hint');

      controller.resetProgress();

      expect(controller.currentSectionIndex, 0);
      expect(controller.currentCode, 'print("a");');
      expect(controller.progress.sectionCompletion, isEmpty);
      expect(controller.progress.isCompleted, isFalse);
      expect(controller.hintHistory, isEmpty);
      expect(controller.attempts, 0);
      expect(controller.selectedQuizAnswer, isNull);
    });
  });

  group('quiz', () {
    test('selecting the correct answer reveals a correct result', () {
      final controller = _controller();
      addTearDown(controller.dispose);
      controller.setSection(2);

      controller.selectQuizAnswer(1);

      expect(controller.selectedQuizAnswer, 1);
      expect(controller.showQuizResult, isTrue);
      expect(controller.isQuizAnswerCorrect, isTrue);
      expect(controller.attempts, 1);
    });

    test('selecting a wrong answer reveals an incorrect result', () {
      final controller = _controller();
      addTearDown(controller.dispose);
      controller.setSection(2);

      controller.selectQuizAnswer(0);

      expect(controller.isQuizAnswerCorrect, isFalse);
    });

    test('no answer selected is never correct', () {
      final controller = _controller();
      addTearDown(controller.dispose);
      controller.setSection(2);

      expect(controller.isQuizAnswerCorrect, isFalse);
    });

    test('next and previous question reset the selection', () {
      final controller = _controller();
      addTearDown(controller.dispose);
      controller.setSection(2);

      controller.selectQuizAnswer(1);
      controller.nextQuizQuestion();

      expect(controller.currentQuizQuestionIndex, 1);
      expect(controller.selectedQuizAnswer, isNull);
      expect(controller.showQuizResult, isFalse);
      expect(controller.isLastQuizQuestion, isTrue);

      controller.nextQuizQuestion();
      expect(controller.currentQuizQuestionIndex, 1);

      controller.previousQuizQuestion();
      expect(controller.currentQuizQuestionIndex, 0);

      controller.previousQuizQuestion();
      expect(controller.currentQuizQuestionIndex, 0);
    });

    test('submission flags toggle', () {
      final controller = _controller();
      addTearDown(controller.dispose);

      controller.submitQuiz();
      expect(controller.isSubmittingQuiz, isTrue);

      controller.finishQuizSubmission();
      expect(controller.isSubmittingQuiz, isFalse);
    });

    test('currentQuizQuestion is null when the lesson has no quiz', () {
      final controller = _controller(
        lesson: _lesson(
          questions: const [],
          sections: [_section('theory', SectionType.theory)],
        ),
      );
      addTearDown(controller.dispose);

      expect(controller.currentQuizQuestion, isNull);
      expect(controller.quizProgress, 0);
    });
  });

  group('code execution', () {
    test('runCode prints output for code containing print()', () async {
      final controller = _controller();
      addTearDown(controller.dispose);
      controller.setCode('print("hi");');

      controller.runCode();

      expect(controller.isRunningCode, isTrue);
      expect(controller.codeOutput, startsWith('Running code...'));

      await Future<void>.delayed(const Duration(milliseconds: 1100));

      expect(controller.isRunningCode, isFalse);
      expect(controller.codeOutput, contains('Hello, CodeBro!'));
      expect(controller.codeOutput, contains('Execution completed'));
    });

    test('runCode reports no output when code does not print', () async {
      final controller = _controller();
      addTearDown(controller.dispose);
      controller.setCode('final x = 1;');

      controller.runCode();
      await Future<void>.delayed(const Duration(milliseconds: 1100));

      expect(controller.codeOutput, contains('No output generated.'));
    });

    test('clearOutput empties the console', () {
      final controller = _controller();
      addTearDown(controller.dispose);

      controller.runCode();
      controller.clearOutput();

      expect(controller.codeOutput, isEmpty);
    });

    test('runCode after dispose does not notify listeners', () async {
      final controller = _controller();
      controller.runCode();
      controller.dispose();

      await Future<void>.delayed(const Duration(milliseconds: 1100));

      expect(controller.isRunningCode, isTrue);
    });
  });

  group('hints', () {
    test('useHint appends and clearHints clears', () {
      final controller = _controller();
      addTearDown(controller.dispose);

      controller.useHint('first');
      controller.useHint('second');

      expect(controller.hintHistory, ['first', 'second']);

      controller.clearHints();
      expect(controller.hintHistory, isEmpty);
    });

    test('hintHistory is unmodifiable', () {
      final controller = _controller();
      addTearDown(controller.dispose);
      controller.useHint('first');

      expect(() => controller.hintHistory.add('x'), throwsUnsupportedError);
    });
  });

  group('getCodeDiff', () {
    test('identical code has no differences', () {
      final controller = _controller();
      addTearDown(controller.dispose);
      controller.setCode('a\nb');

      final diff = controller.getCodeDiff('a\nb');

      expect(diff.hasDifferences, isFalse);
      expect(diff.changes.map((c) => c.type), everyElement(DiffType.unchanged));
    });

    test('detects changed lines', () {
      final controller = _controller();
      addTearDown(controller.dispose);
      controller.setCode('a\nB\nd');

      final diff = controller.getCodeDiff('a\nb\nc');

      expect(diff.hasDifferences, isTrue);
      expect(diff.changes, hasLength(3));
      expect(diff.changes[0].type, DiffType.unchanged);
      expect(diff.changes[1].type, DiffType.changed);
      expect(diff.changes[1].originalLine, 'b');
      expect(diff.changes[1].modifiedLine, 'B');
      expect(diff.changes[2].type, DiffType.changed);
      expect(diff.changes[2].originalLine, 'c');
      expect(diff.changes[2].modifiedLine, 'd');
    });

    test('marks appended lines as added', () {
      final controller = _controller();
      addTearDown(controller.dispose);
      controller.setCode('a\nb');

      final diff = controller.getCodeDiff('a');

      expect(diff.changes[1].type, DiffType.added);
      expect(diff.changes[1].modifiedLine, 'b');
    });

    test('marks removed trailing lines', () {
      final controller = _controller();
      addTearDown(controller.dispose);
      controller.setCode('a');

      final diff = controller.getCodeDiff('a\nb');

      expect(diff.changes[1].type, DiffType.removed);
      expect(diff.changes[1].originalLine, 'b');
    });
  });

  group('LessonDataService', () {
    test('getLessonById returns the match and falls back to the first', () {
      expect(
        LessonDataService.getLessonById('flutter-basics-2').title,
        'Layouts & Navigation',
      );
      expect(
        LessonDataService.getLessonById('missing').id,
        LessonDataService.sampleLessons.first.id,
      );
    });

    test('getLessonsByCategory filters by category', () {
      final flutter = LessonDataService.getLessonsByCategory('Flutter');

      expect(flutter, isNotEmpty);
      expect(flutter.every((l) => l.category == 'Flutter'), isTrue);
    });

    test('categories are unique', () {
      final categories = LessonDataService.categories;

      expect(categories.toSet().length, categories.length);
    });
  });
}
