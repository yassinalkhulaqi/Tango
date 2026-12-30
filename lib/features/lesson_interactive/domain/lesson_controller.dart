import 'package:flutter/material.dart';
import './lesson_models.dart';

class LessonController extends ChangeNotifier {
  final Lesson _lesson;
  LessonProgress _progress;
  String _currentCode = '';
  int _currentSectionIndex = 0;
  int _currentQuizQuestionIndex = 0;
  int? _selectedQuizAnswer;
  bool _showQuizResult = false;
  bool _isRunningCode = false;
  String _codeOutput = '';
  bool _isSubmittingQuiz = false;
  bool _isMarkingComplete = false;
  final List<String> _hintHistory = [];
  int _attempts = 0;
  bool _disposed = false;

  LessonController({required this._lesson, required this._progress}) {
    _currentCode = _lesson.sections.isNotEmpty
        ? _lesson.sections.first.codeExample
        : '';
    _currentSectionIndex = 0;
  }

  Lesson get lesson => _lesson;
  LessonProgress get progress => _progress;
  String get currentCode => _currentCode;
  int get currentSectionIndex => _currentSectionIndex;
  int get currentQuizQuestionIndex => _currentQuizQuestionIndex;
  int? get selectedQuizAnswer => _selectedQuizAnswer;
  bool get showQuizResult => _showQuizResult;
  bool get isRunningCode => _isRunningCode;
  String get codeOutput => _codeOutput;
  bool get isSubmittingQuiz => _isSubmittingQuiz;
  bool get isMarkingComplete => _isMarkingComplete;
  List<String> get hintHistory => List.unmodifiable(_hintHistory);
  int get attempts => _attempts;

  LessonSection get currentSection {
    if (_currentSectionIndex >= 0 &&
        _currentSectionIndex < _lesson.sections.length) {
      return _lesson.sections[_currentSectionIndex];
    }
    // Defensive fallback: an empty/malformed lesson must not crash the
    // player with a StateError from `.first`; the screen shows an empty state.
    return const LessonSection(
      id: 'empty',
      title: '',
      content: '',
      codeExample: '',
      explanation: '',
      type: SectionType.theory,
      order: 0,
    );
  }

  bool get hasSections => _lesson.sections.isNotEmpty;

  LessonQuizQuestion? get currentQuizQuestion {
    if (_currentQuizQuestionIndex >= 0 &&
        _currentQuizQuestionIndex < _lesson.quizQuestions.length) {
      return _lesson.quizQuestions[_currentQuizQuestionIndex];
    }
    return null;
  }

  bool get isLastSection => _currentSectionIndex >= _lesson.sections.length - 1;

  bool get isLastQuizQuestion =>
      _currentQuizQuestionIndex >= _lesson.quizQuestions.length - 1;

  int get completedSections =>
      _progress.sectionCompletion.values.where((done) => done).length;

  double get sectionProgress {
    if (_lesson.sections.isEmpty) return 0.0;
    return (_currentSectionIndex + 1) / _lesson.sections.length;
  }

  double get quizProgress {
    if (_lesson.quizQuestions.isEmpty) return 0.0;
    return (_currentQuizQuestionIndex + 1) / _lesson.quizQuestions.length;
  }

  bool get sectionCompleted {
    return _progress.sectionCompletion[currentSection.id] ?? false;
  }

  bool get canProceedToNextSection {
    return sectionCompleted || currentSection.type != SectionType.quiz;
  }

  void setCode(String code) {
    _currentCode = code;
    notifyListeners();
  }

  void setSection(int index) {
    if (index >= 0 && index < _lesson.sections.length) {
      _currentSectionIndex = index;
      _currentCode = _lesson.sections[index].codeExample;
      _selectedQuizAnswer = null;
      _showQuizResult = false;
      _codeOutput = '';
      notifyListeners();
    }
  }

  void nextSection() {
    if (!isLastSection) {
      // Reading a section counts as completing it for the progress summary;
      // otherwise the completion card stays at "0 / N" after a full read.
      final currentId = currentSection.id;
      if (_progress.sectionCompletion[currentId] != true) {
        _progress = _progress.copyWith(
          sectionCompletion: {..._progress.sectionCompletion, currentId: true},
        );
      }
      setSection(_currentSectionIndex + 1);
    }
  }

  void previousSection() {
    if (_currentSectionIndex > 0) {
      setSection(_currentSectionIndex - 1);
    }
  }

  void markSectionCompleted() {
    _progress = _progress.copyWith(
      sectionCompletion: {
        ..._progress.sectionCompletion,
        currentSection.id: true,
      },
      currentSectionIndex: _currentSectionIndex < _lesson.sections.length - 1
          ? _currentSectionIndex + 1
          : _currentSectionIndex,
    );
    _attempts++;
    notifyListeners();
  }

  void selectQuizAnswer(int answerIndex) {
    _selectedQuizAnswer = answerIndex;
    _showQuizResult = true;
    _attempts++;
    notifyListeners();
  }

  bool get isQuizAnswerCorrect {
    if (_selectedQuizAnswer == null) return false;
    return _selectedQuizAnswer == currentQuizQuestion?.correctIndex;
  }

  void nextQuizQuestion() {
    if (!isLastQuizQuestion) {
      _currentQuizQuestionIndex++;
      _selectedQuizAnswer = null;
      _showQuizResult = false;
      notifyListeners();
    }
  }

  void previousQuizQuestion() {
    if (_currentQuizQuestionIndex > 0) {
      _currentQuizQuestionIndex--;
      _selectedQuizAnswer = null;
      _showQuizResult = false;
      notifyListeners();
    }
  }

  void submitQuiz() {
    _isSubmittingQuiz = true;
    notifyListeners();
  }

  void finishQuizSubmission() {
    _isSubmittingQuiz = false;
    notifyListeners();
  }

  void runCode() {
    _isRunningCode = true;
    _codeOutput = 'Running code...\n';
    notifyListeners();

    Future.delayed(const Duration(seconds: 1), () {
      if (_disposed) return;
      _codeOutput += _executeCode(_currentCode);
      _codeOutput += '\nExecution completed in 240ms.';
      _isRunningCode = false;
      notifyListeners();
    });
  }

  String _executeCode(String code) {
    if (code.contains('print(')) {
      return 'Hello, CodeBro!\nCode executed successfully.';
    }
    return 'No output generated.';
  }

  void clearOutput() {
    _codeOutput = '';
    notifyListeners();
  }

  void useHint(String hint) {
    _hintHistory.add(hint);
    notifyListeners();
  }

  void clearHints() {
    _hintHistory.clear();
    notifyListeners();
  }

  void markLessonComplete() {
    _isMarkingComplete = true;
    notifyListeners();

    Future.delayed(const Duration(seconds: 1), () {
      final allComplete = <String, bool>{
        for (final section in _lesson.sections) section.id: true,
      };
      _progress = _progress.copyWith(
        isCompleted: true,
        completedAt: DateTime.now(),
        xpEarned: _lesson.xpReward,
        sectionCompletion: allComplete,
      );
      _isMarkingComplete = false;
      notifyListeners();
    });
  }

  CodeDiff getCodeDiff(String originalCode) {
    final originalLines = originalCode.split('\n');
    final modifiedLines = _currentCode.split('\n');
    final changes = <DiffChange>[];
    final maxLength = originalLines.length > modifiedLines.length
        ? originalLines.length
        : modifiedLines.length;

    for (int i = 0; i < maxLength; i++) {
      final original = i < originalLines.length ? originalLines[i] : '';
      final modified = i < modifiedLines.length ? modifiedLines[i] : '';
      if (original == modified) {
        changes.add(
          DiffChange(
            lineNumber: i + 1,
            originalLine: original,
            modifiedLine: modified,
            type: DiffType.unchanged,
          ),
        );
      } else if (original.isEmpty) {
        changes.add(
          DiffChange(
            lineNumber: i + 1,
            originalLine: '',
            modifiedLine: modified,
            type: DiffType.added,
          ),
        );
      } else if (modified.isEmpty) {
        changes.add(
          DiffChange(
            lineNumber: i + 1,
            originalLine: original,
            modifiedLine: '',
            type: DiffType.removed,
          ),
        );
      } else {
        changes.add(
          DiffChange(
            lineNumber: i + 1,
            originalLine: original,
            modifiedLine: modified,
            type: DiffType.changed,
          ),
        );
      }
    }

    return CodeDiff(
      originalCode: originalCode,
      modifiedCode: _currentCode,
      changes: changes,
      hasDifferences: _currentCode != originalCode,
    );
  }

  void resetProgress() {
    _progress = LessonProgress(
      lessonId: _lesson.id,
      currentSectionIndex: 0,
      sectionCompletion: {},
      quizAnswers: {},
      xpEarned: 0,
      isCompleted: false,
    );
    _currentSectionIndex = 0;
    _currentCode = _lesson.sections.isNotEmpty
        ? _lesson.sections.first.codeExample
        : '';
    _selectedQuizAnswer = null;
    _showQuizResult = false;
    _codeOutput = '';
    _hintHistory.clear();
    _attempts = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
