import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../data/quiz_dto.dart';
import '../../domain/quiz_model.dart';
import '../widgets/quiz_option_card.dart';

/// Plays a server-authored quiz. Correctness is NOT revealed while answering:
/// the server grades the whole submission and returns the review data used by
/// [QuizResultPage].
class QuizPage extends StatefulWidget {
  final List<QuizQuestion> questions;

  /// Submits the selected options and returns the graded result. Returning
  /// null means the request failed; the page stays and offers a retry.
  final Future<QuizAttemptResult?> Function(List<QuizAnswer> answers)? onSubmit;

  const QuizPage({super.key, required this.questions, this.onSubmit});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  int _currentIndex = 0;
  late final List<int?> _selected;
  bool _submitting = false;
  bool _submitFailed = false;

  @override
  void initState() {
    super.initState();
    _selected = List<int?>.filled(widget.questions.length, null);
  }

  void _selectAnswer(int optionIndex) {
    if (_submitting) return;
    setState(() {
      _selected[_currentIndex] = optionIndex;
      _submitFailed = false;
    });
  }

  bool get _isLast => _currentIndex == widget.questions.length - 1;

  Future<void> _next() async {
    if (_submitting) return;
    if (!_isLast) {
      setState(() => _currentIndex++);
      return;
    }
    await _submit();
  }

  List<QuizAnswer> _buildAnswers() {
    final answers = <QuizAnswer>[];
    for (var i = 0; i < widget.questions.length; i++) {
      final index = _selected[i];
      if (index == null) continue;
      final question = widget.questions[i];
      final optionId = question.optionIdAt(index);
      if (optionId == null) {
        // Server quizzes always carry option ids. A missing id means the
        // payload was malformed; signal failure rather than submit garbage.
        throw StateError('Missing option id for question ${question.id}');
      }
      answers.add(QuizAnswer(questionId: question.id, optionId: optionId));
    }
    return answers;
  }

  Future<void> _submit() async {
    if (_submitting) return;
    List<QuizAnswer> answers;
    try {
      answers = _buildAnswers();
    } on StateError {
      setState(() => _submitFailed = true);
      return;
    }

    setState(() {
      _submitting = true;
      _submitFailed = false;
    });

    final result = await widget.onSubmit?.call(answers);

    if (!mounted) return;
    setState(() => _submitting = false);

    if (result == null) {
      // Persistent inline error (rendered above the action button) keeps the
      // retry control visible instead of hiding it behind a snackbar.
      setState(() => _submitFailed = true);
      return;
    }

    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => QuizResultPage(
          questions: widget.questions,
          selected: List<int?>.from(_selected),
          result: result,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final question = widget.questions[_currentIndex];
    final progress = (_currentIndex + 1) / widget.questions.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(progress),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${l10n.question} ${_currentIndex + 1} / ${widget.questions.length}',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      question.question,
                      style: AppTextStyles.titleLarge.copyWith(fontSize: 20),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    ...List.generate(question.options.length, (i) {
                      final selected = _selected[_currentIndex] == i;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: QuizOptionCard(
                          text: question.options[i],
                          isSelected: selected,
                          // Answers are revealed only after server grading.
                          isCorrect: false,
                          isRevealed: false,
                          onTap: () => _selectAnswer(i),
                        ),
                      );
                    }),
                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              ),
            ),
            _buildActionBar(l10n),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(double progress) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(
          bottom: BorderSide(color: AppColors.cardBorder, width: 1),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppLocalizations.of(context).quizTitle,
                style: AppTextStyles.titleMedium.copyWith(fontSize: 18),
              ),
              Text(
                '${_currentIndex + 1} / ${widget.questions.length}',
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: AppRadius.circular(AppRadius.md),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppColors.cardBorder,
              valueColor: const AlwaysStoppedAnimation(AppColors.primaryBlue),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBar(AppLocalizations l10n) {
    final answered = _selected[_currentIndex] != null;
    final canFinish = answered && !_submitting;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(
          top: BorderSide(color: AppColors.cardBorder, width: 1),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_submitFailed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: AppColors.pink,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      l10n.quizSubmitFailed,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.pink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: canFinish ? _next : null,
              child: _submitting
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(l10n.quizSubmitting),
                      ],
                    )
                  : Text(_isLast ? l10n.finishQuiz : l10n.next),
            ),
          ),
        ],
      ),
    );
  }
}

class QuizResultPage extends StatelessWidget {
  final List<QuizQuestion> questions;
  final List<int?> selected;
  final QuizAttemptResult result;

  const QuizResultPage({
    super.key,
    required this.questions,
    required this.selected,
    required this.result,
  });

  QuestionReview? _reviewFor(String questionId) {
    for (final review in result.reviews) {
      if (review.questionId == questionId) return review;
    }
    return null;
  }

  String? _optionLabel(
    QuizQuestion question,
    String? optionId,
    List<QuizOption> reviewOptions,
  ) {
    if (optionId == null) return null;
    final index = question.optionIds.indexOf(optionId);
    if (index >= 0 && index < question.options.length) {
      return question.options[index];
    }
    for (final option in reviewOptions) {
      if (option.id == optionId) return option.label;
    }
    return optionId;
  }

  bool _isWrong(int index, QuizQuestion question, QuestionReview? review) {
    if (review != null) return !review.isCorrect;
    final answer = selected[index];
    if (answer == null) return false;
    if (question.hasLocalAnswerKey) return answer != question.correctIndex;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final percent = (result.scorePercent * 100).round();
    final perfect =
        result.totalQuestions > 0 &&
        result.correctAnswers == result.totalQuestions;

    final wrong = <int>[];
    for (var i = 0; i < questions.length; i++) {
      final review = _reviewFor(questions[i].id);
      if (_isWrong(i, questions[i], review)) wrong.add(i);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.quizComplete,
                      style: AppTextStyles.displayMedium.copyWith(fontSize: 26),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _ScoreCard(
                      percent: percent,
                      correct: result.correctAnswers,
                      total: result.totalQuestions,
                      xp: result.xpAwarded,
                      perfect: perfect,
                      xpLabel: l10n.xpEarned,
                    ),
                    if (wrong.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxl),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          l10n.reviewMistakes,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontSize: 17,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ...wrong.map(
                        (index) => _ReviewCard(
                          question: questions[index],
                          selectedIndex: selected.length > index
                              ? selected[index]
                              : null,
                          review: _reviewFor(questions[index].id),
                          optionLabel: _optionLabel,
                          yourAnswerLabel: l10n.quizYourAnswer,
                          correctAnswerLabel: l10n.quizCorrectAnswer,
                          explanationLabel: l10n.quizExplanation,
                          notAnsweredLabel: l10n.quizNotAnswered,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xxl),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst),
                        child: Text(l10n.backToCourses),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({
    required this.percent,
    required this.correct,
    required this.total,
    required this.xp,
    required this.perfect,
    required this.xpLabel,
  });

  final int percent;
  final int correct;
  final int total;
  final int xp;
  final bool perfect;
  final String xpLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.circular(AppRadius.xxl),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [AppShadows.soft],
      ),
      child: Column(
        children: [
          Text(
            '$percent%',
            style: AppTextStyles.displayLarge.copyWith(
              color: perfect ? AppColors.green : AppColors.primaryBlue,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '$correct / $total',
            style: AppTextStyles.bodyLarge.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                perfect ? Icons.emoji_events_rounded : Icons.bolt_rounded,
                size: 18,
                color: AppColors.primaryYellow,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '$xpLabel: +$xp',
                style: AppTextStyles.labelLarge.copyWith(
                  color: AppColors.primaryYellow,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (perfect) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.correct,
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.green,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.question,
    required this.selectedIndex,
    required this.review,
    required this.optionLabel,
    required this.yourAnswerLabel,
    required this.correctAnswerLabel,
    required this.explanationLabel,
    required this.notAnsweredLabel,
  });

  final QuizQuestion question;
  final int? selectedIndex;
  final QuestionReview? review;
  final String? Function(QuizQuestion, String?, List<QuizOption>) optionLabel;
  final String yourAnswerLabel;
  final String correctAnswerLabel;
  final String explanationLabel;
  final String notAnsweredLabel;

  @override
  Widget build(BuildContext context) {
    final selectedId =
        review?.selectedOptionId ??
        (selectedIndex != null ? question.optionIdAt(selectedIndex!) : null);
    final correctId =
        review?.correctOptionId ??
        (question.hasLocalAnswerKey
            ? question.optionIdAt(question.correctIndex)
            : null);
    final yourAnswer =
        selectedIndex != null &&
            selectedIndex! >= 0 &&
            selectedIndex! < question.options.length
        ? question.options[selectedIndex!]
        : optionLabel(question, selectedId, review?.options ?? const []) ??
              notAnsweredLabel;
    final correctAnswer =
        optionLabel(question, correctId, review?.options ?? const []) ?? '—';
    final explanation = (review?.explanation?.isNotEmpty ?? false)
        ? review!.explanation!
        : question.explanation;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: AppRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question.question,
            style: AppTextStyles.bodyLarge.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _AnswerLine(
            icon: Icons.close_rounded,
            color: AppColors.pink,
            label: yourAnswerLabel,
            value: yourAnswer,
          ),
          const SizedBox(height: AppSpacing.xs),
          _AnswerLine(
            icon: Icons.check_rounded,
            color: AppColors.green,
            label: correctAnswerLabel,
            value: correctAnswer,
          ),
          if (explanation.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withValues(alpha: 0.08),
                borderRadius: AppRadius.circular(AppRadius.md),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    explanationLabel,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    explanation,
                    style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AnswerLine extends StatelessWidget {
  const _AnswerLine({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textPrimary,
              ),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextSpan(text: value),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
