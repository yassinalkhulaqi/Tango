import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../data/lesson_repository.dart';
import '../../../progress/data/progress_repository.dart';
import '../../../../core/ui/app_states.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../domain/lesson_models.dart';
import '../../domain/lesson_controller.dart';
import '../widgets/code_editor_widget.dart';
import '../widgets/lesson_content_widget.dart';
import '../widgets/quiz_embedded_widget.dart';
import '../widgets/lesson_progress_widget.dart';
import '../widgets/lesson_completion_widget.dart';
import '../widgets/lesson_diff_widget.dart';

class LessonPlayerScreen extends ConsumerStatefulWidget {
  final String lessonId;

  const LessonPlayerScreen({super.key, required this.lessonId});

  @override
  ConsumerState<LessonPlayerScreen> createState() => _LessonPlayerScreenState();
}

class _LessonPlayerScreenState extends ConsumerState<LessonPlayerScreen>
    with TickerProviderStateMixin {
  LessonController? _controller;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  bool _showDiff = false;
  bool _loading = true;
  bool _failed = false;
  bool _completing = false;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: AppMotion.smooth,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );
    _fadeController.forward();
    _loadRemoteLesson();
  }

  Future<void> _loadRemoteLesson() async {
    try {
      final lesson = await ref.read(
        lessonFutureProvider(widget.lessonId).future,
      );
      if (!mounted) return;
      if (lesson == null) {
        setState(() {
          _loading = false;
          _failed = true;
        });
        return;
      }
      final previous = _controller;
      previous?.removeListener(_onControllerChanged);
      final controller = LessonController(
        lesson: lesson,
        progress: LessonProgress(
          lessonId: lesson.id,
          currentSectionIndex: 0,
          sectionCompletion: const <String, bool>{},
          quizAnswers: const <String, LessonQuizQuestion>{},
          xpEarned: 0,
          isCompleted: lesson.isCompleted,
        ),
      );
      controller.addListener(_onControllerChanged);
      previous?.dispose();
      setState(() {
        _controller = controller;
        _loading = false;
        _failed = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _retry() {
    setState(() {
      _loading = true;
      _failed = false;
    });
    ref.invalidate(lessonFutureProvider(widget.lessonId));
    _loadRemoteLesson();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  /// Persists completion to the API (XP/streak/quests are awarded server
  /// side) and only then plays the local success moment. A failed request
  /// shows a retry instead of a fake success overlay.
  Future<void> _completeLesson(LessonController controller) async {
    if (_completing) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => _completing = true);
    try {
      await ref
          .read(progressRepositoryProvider)
          .completeLesson(widget.lessonId);
      if (!mounted) return;
      // Refresh dashboard XP/streak/progress after the server-side award.
      ref.invalidate(homeDashboardProvider);
      controller.markLessonComplete();
    } on Object {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorMessage)));
    } finally {
      if (mounted) setState(() => _completing = false);
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_onControllerChanged);
    _controller?.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final l10n = AppLocalizations.of(context);
    if (_loading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: AppLoadingView(message: l10n.loading)),
      );
    }
    if (_failed || controller == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: AppErrorView(message: l10n.errorMessage, onRetry: _retry),
        ),
      );
    }
    if (!controller.hasSections) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: l10n.back,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Text(
            controller.lesson.title,
            style: AppTextStyles.titleMedium,
          ),
        ),
        body: SafeArea(
          child: AppEmptyView(
            title: l10n.emptyTitle,
            message: l10n.noQuestions,
            actionLabel: l10n.back,
            onAction: () => Navigator.of(context).maybePop(),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const GradientBackground(),
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                children: [
                  _buildHeader(controller),
                  Expanded(child: _buildBody(controller)),
                  _buildBottomBar(controller),
                ],
              ),
            ),
          ),
          if (_showDiff) _buildDiffOverlay(context, controller),
          if (controller.isMarkingComplete) _buildCompletionOverlay(controller),
        ],
      ),
    );
  }

  Widget _buildHeader(LessonController controller) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: AppGradients.primary,
                  borderRadius: AppRadius.circular(AppRadius.md),
                  boxShadow: [
                    AppGradients.glow(AppColors.primaryBlue, blurRadius: 12),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.school_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Icon(
                  Icons.close_rounded,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            controller.lesson.title,
            style: AppTextStyles.displayMedium.copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${controller.lesson.category} • ${AppLocalizations.of(context).level} ${controller.lesson.level} • ${controller.lesson.estimatedMinutes} min',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          LessonProgressWidget(
            progress: controller.sectionProgress,
            completed: controller.completedSections,
            total: controller.lesson.totalSections,
          ),
        ],
      ),
    );
  }

  Widget _buildBody(LessonController controller) {
    final section = controller.currentSection;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '${controller.currentSectionIndex + 1}',
                    style: const TextStyle(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.title,
                      style: AppTextStyles.titleLarge.copyWith(fontSize: 20),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (section.content.isNotEmpty && !section.hasBlocks)
                      Text(
                        section.content,
                        style: AppTextStyles.bodyLarge.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.7,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          _buildSectionContent(controller, section),
          const SizedBox(height: AppSpacing.xxl),
          if (section.explanation.isNotEmpty)
            _buildExplanationBox(section.explanation),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _buildSectionContent(
    LessonController controller,
    LessonSection section,
  ) {
    switch (section.type) {
      case SectionType.code:
      case SectionType.interactive:
        return CodeEditorWidget(
          initialCode: section.codeExample,
          onCodeChanged: controller.setCode,
          onRunPressed: controller.runCode,
          isRunning: controller.isRunningCode,
          output: controller.codeOutput,
        );
      case SectionType.quiz:
        return QuizEmbeddedWidget(
          question: controller.currentQuizQuestion!,
          selectedAnswer: controller.selectedQuizAnswer,
          showResult: controller.showQuizResult,
          onAnswerSelected: controller.selectQuizAnswer,
          onNext: controller.nextQuizQuestion,
          isSubmitting: controller.isSubmittingQuiz,
        );
      case SectionType.theory:
        return LessonContentWidget(
          content: section.content,
          codeExample: section.codeExample,
          explanation: section.explanation,
          blocks: section.blocks,
        );
      case SectionType.challenge:
        return _buildChallengeSection(controller);
      case SectionType.summary:
        return _buildSummarySection(controller);
    }
  }

  Widget _buildChallengeSection(LessonController controller) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: AppGradients.reward,
        borderRadius: AppRadius.circular(AppRadius.xxl),
        boxShadow: [AppGradients.glow(AppColors.primaryYellow, blurRadius: 20)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flag_rounded, color: Colors.white, size: 24),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context).challenge,
                      style: AppTextStyles.titleLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      AppLocalizations.of(context).fixBugPrompt,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          CodeEditorWidget(
            initialCode: 'void main() {\n  print(\\"Helo World\\");\n}',
            onCodeChanged: controller.setCode,
            onRunPressed: controller.runCode,
            isRunning: controller.isRunningCode,
            output: controller.codeOutput,
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: PremiumLessonButton(
              text: AppLocalizations.of(context).submitSolution,
              onPressed: () {
                setState(() => _showDiff = true);
              },
              gradient: AppGradients.neonGreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummarySection(LessonController controller) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.circular(AppRadius.xxl),
        border: Border.all(color: AppColors.cardBorder, width: 1),
        boxShadow: [AppGradients.cardShadow()],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.description,
                color: AppColors.primaryBlue,
                size: 24,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).lessonComplete,
                  style: AppTextStyles.titleLarge.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSummaryItem(
            icon: Icons.check_circle_rounded,
            label: AppLocalizations.of(context).sectionsCompleted,
            value:
                '${controller.completedSections} / ${controller.lesson.totalSections}',
            color: AppColors.primaryGreen,
          ),
          const SizedBox(height: AppSpacing.md),
          _buildSummaryItem(
            icon: Icons.bolt_rounded,
            label: AppLocalizations.of(context).xpReward,
            value: '+${controller.lesson.xpReward} XP',
            color: AppColors.primaryYellow,
          ),
          const SizedBox(height: AppSpacing.md),
          _buildSummaryItem(
            icon: Icons.access_time_rounded,
            label: AppLocalizations.of(context).timeSpent,
            value: '${controller.lesson.estimatedMinutes} min',
            color: AppColors.primaryCyan,
          ),
          const SizedBox(height: AppSpacing.xxl),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: PremiumLessonButton(
              text: controller.lesson.isCompleted
                  ? AppLocalizations.of(context).reviewLesson
                  : '${AppLocalizations.of(context).completeLesson} · ${AppLocalizations.of(context).xpEarned}',
              onPressed: _completing ? null : () => _completeLesson(controller),
              gradient: AppGradients.primary,
              isLoading: _completing || controller.isMarkingComplete,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: Center(child: Icon(icon, color: color, size: 16)),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: AppTextStyles.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExplanationBox(String explanation) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: AppRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.cardBorder, width: 1),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.lightbulb_rounded,
            color: AppColors.primaryYellow,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              explanation,
              style: AppTextStyles.bodyLarge.copyWith(
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(LessonController controller) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(
          top: BorderSide(color: AppColors.cardBorder, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          if (controller.currentSectionIndex > 0)
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: controller.previousSection,
                  icon: const Icon(Icons.arrow_back_rounded, size: 20),
                  label: Text(AppLocalizations.of(context).previousSection),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.circular(AppRadius.xl),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 52,
              child: PremiumLessonButton(
                text: controller.isLastSection
                    ? controller.lesson.isCompleted
                          ? AppLocalizations.of(context).reviewLesson
                          : AppLocalizations.of(context).completeLesson
                    : AppLocalizations.of(context).nextSection,
                onPressed: controller.isLastSection
                    ? () => _completeLesson(controller)
                    : controller.nextSection,
                gradient: AppGradients.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiffOverlay(BuildContext context, LessonController controller) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.8),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppLocalizations.of(context).codeComparison,
                    style: AppTextStyles.titleLarge.copyWith(fontSize: 20),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _showDiff = false),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    tooltip: AppLocalizations.of(context).closeComparison,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: LessonDiffWidget(
                  diff: controller.getCodeDiff(
                    'void main() {\n  print("Hello World");\n}',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: PremiumLessonButton(
                  text: AppLocalizations.of(context).closeComparison,
                  onPressed: () => setState(() => _showDiff = false),
                  gradient: AppGradients.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompletionOverlay(LessonController controller) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.85),
        child: SafeArea(
          child: Center(
            child: LessonCompletionWidget(
              xpEarned: controller.lesson.xpReward,
              onClose: () {
                Navigator.of(context).pop();
              },
            ),
          ),
        ),
      ),
    );
  }
}

class PremiumLessonButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final LinearGradient gradient;

  const PremiumLessonButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.gradient = AppGradients.primary,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    return AnimatedContainer(
      duration: AppMotion.fast,
      decoration: BoxDecoration(
        gradient: enabled ? gradient : null,
        color: enabled ? null : AppColors.cardBorder.withValues(alpha: 0.4),
        borderRadius: AppRadius.circular(AppRadius.xl),
        boxShadow: enabled
            ? [AppGradients.glow(AppColors.primaryBlue, blurRadius: 20)]
            : [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.circular(AppRadius.xl),
          onTap: enabled ? onPressed : null,
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : Text(
                    text,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class GradientBackground extends StatelessWidget {
  const GradientBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF070A0F), Color(0xFF0C111A), Color(0xFF080D14)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );
  }
}
