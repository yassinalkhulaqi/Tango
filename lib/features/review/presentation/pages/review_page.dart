import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/string_keys.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/ui/design_system.dart';
import '../controllers/review_session_controller.dart';

class ReviewPage extends ConsumerStatefulWidget {
  const ReviewPage({super.key});

  @override
  ConsumerState<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends ConsumerState<ReviewPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(reviewSessionControllerProvider.notifier).start();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(reviewSessionControllerProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Text(
          l10n.reviewTitle,
          style: AppTextStyles.titleLarge.copyWith(fontSize: 20),
        ),
      ),
      body: SafeArea(
        child: switch (state.phase) {
          ReviewPhase.loading => const Center(
            child: CircularProgressIndicator(),
          ),
          ReviewPhase.empty => AppEmptyView(
            title: l10n.reviewEmpty,
            message: l10n.reviewEmptyMessage,
          ),
          ReviewPhase.failure => AppErrorView(
            message: l10n.errorMessage,
            onRetry: () =>
                ref.read(reviewSessionControllerProvider.notifier).start(),
          ),
          ReviewPhase.finished => _Summary(
            correct: state.correctCount,
            total: state.total,
            onRestart: () =>
                ref.read(reviewSessionControllerProvider.notifier).restart(),
          ),
          ReviewPhase.answering || ReviewPhase.revealed => _QuestionView(
            state: state,
            onSelect: (optionId) => ref
                .read(reviewSessionControllerProvider.notifier)
                .reveal(optionId),
            onNext: () =>
                ref.read(reviewSessionControllerProvider.notifier).next(),
          ),
        },
      ),
    );
  }
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({
    required this.state,
    required this.onSelect,
    required this.onNext,
  });

  final ReviewSessionState state;
  final ValueChanged<String> onSelect;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final item = state.current!;
    final revealed = state.phase == ReviewPhase.revealed;
    final selected = item.options
        .where((o) => o.id == state.revealedOptionId)
        .firstOrNull;
    final wasCorrect = selected?.isCorrect ?? false;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.format(StringKeys.reviewProgress, [
                    state.index + 1,
                    state.total,
                  ]),
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              if (item.quizTitle.isNotEmpty)
                Text(
                  item.quizTitle,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: AppRadius.circular(AppRadius.sm),
            child: LinearProgressIndicator(
              value: state.total == 0 ? 0 : (state.index + 1) / state.total,
              minHeight: 6,
              backgroundColor: AppColors.surfaceLight,
              color: AppColors.primaryBlue,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(item.prompt, style: AppTextStyles.titleMedium),
          const SizedBox(height: AppSpacing.lg),
          for (final option in item.options)
            _OptionCard(
              label: option.label,
              state: !revealed
                  ? _OptionState.idle
                  : option.id == state.revealedOptionId
                  ? (option.isCorrect
                        ? _OptionState.correct
                        : _OptionState.wrong)
                  : (option.isCorrect
                        ? _OptionState.correct
                        : _OptionState.idle),
              onTap: revealed ? null : () => onSelect(option.id),
            ),
          if (revealed) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color:
                    (wasCorrect ? AppColors.primaryGreen : AppColors.primaryRed)
                        .withValues(alpha: 0.1),
                borderRadius: AppRadius.circular(AppRadius.lg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wasCorrect ? l10n.reviewCorrect : l10n.reviewIncorrect,
                    style: AppTextStyles.titleSmall.copyWith(
                      color: wasCorrect
                          ? AppColors.primaryGreen
                          : AppColors.primaryRed,
                    ),
                  ),
                  if (item.explanation.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.explanation,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onNext,
                child: Text(state.isLast ? l10n.reviewFinish : l10n.reviewNext),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

enum _OptionState { idle, correct, wrong }

class _OptionCard extends StatelessWidget {
  const _OptionCard({required this.label, required this.state, this.onTap});

  final String label;
  final _OptionState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final accent = switch (state) {
      _OptionState.correct => AppColors.primaryGreen,
      _OptionState.wrong => AppColors.primaryRed,
      _OptionState.idle => AppColors.primaryBlue,
    };
    final highlighted = state != _OptionState.idle;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: highlighted
                  ? accent.withValues(alpha: 0.1)
                  : AppColors.surface,
              borderRadius: AppRadius.circular(AppRadius.lg),
              border: Border.all(
                color: highlighted ? accent : AppColors.cardBorder,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (highlighted)
                  Icon(
                    state == _OptionState.correct
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: accent,
                    size: 18,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.correct,
    required this.total,
    required this.onRestart,
  });

  final int correct;
  final int total;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.verified_rounded,
              size: 56,
              color: AppColors.primaryGreen,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.reviewComplete, style: AppTextStyles.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.format(StringKeys.reviewScore, [correct, total]),
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(onPressed: onRestart, child: Text(l10n.reviewRestart)),
          ],
        ),
      ),
    );
  }
}
