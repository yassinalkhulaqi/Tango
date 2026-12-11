import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../a11y/motion_preferences.dart';
import '../localization/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Animated placeholder block used while content loads.
///
/// Sweeps a soft highlight across the block when motion is allowed and falls
/// back to a static tint when the user prefers reduced motion. Decorative by
/// design, so it is excluded from the accessibility tree.
class SkeletonBlock extends StatefulWidget {
  const SkeletonBlock({
    super.key,
    this.width = double.infinity,
    this.height = 14,
    this.radius = AppRadius.md,
  });

  final double width;
  final double height;
  final double radius;

  @override
  State<SkeletonBlock> createState() => _SkeletonBlockState();
}

class _SkeletonBlockState extends State<SkeletonBlock>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller == null && AppMotionPreferences.animate(context)) {
      _controller = AnimationController(
        vsync: this,
        duration: AppMotion.skeletonSweep,
      )..repeat();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final base = AppColors.surfaceLight;
    final highlight = AppColors.alpha(AppColors.textPrimary, 0.07);

    Widget block(double phase) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: controller == null ? base : null,
          gradient: controller == null
              ? null
              : LinearGradient(
                  colors: [base, highlight, base],
                  stops: const [0.1, 0.5, 0.9],
                  begin: Alignment(-1.6 + phase * 3.2, 0),
                  end: Alignment(-0.6 + phase * 3.2, 0),
                ),
          borderRadius: AppRadius.circular(widget.radius),
        ),
      );
    }

    return ExcludeSemantics(
      child: controller == null
          ? block(0)
          : AnimatedBuilder(
              animation: controller,
              builder: (context, _) => block(controller.value),
            ),
    );
  }
}

/// Canonical loading state: a spinner, an optional message and skeleton lines.
class AppLoadingView extends StatelessWidget {
  const AppLoadingView({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: message ?? AppLocalizations.of(context).loading,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.primaryBlue),
            AppSpacing.verticalLg,
            const SizedBox(
              width: 220,
              child: Column(
                children: [
                  SkeletonBlock(width: 220, height: 18),
                  AppSpacing.verticalMd,
                  SkeletonBlock(width: 180, height: 12),
                  AppSpacing.verticalMd,
                  SkeletonBlock(width: 200, height: 12),
                ],
              ),
            ),
            if (message != null) ...[
              AppSpacing.verticalLg,
              Text(message!, style: AppTextStyles.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}

/// Canonical empty state with an optional call to action.
class AppEmptyView extends StatelessWidget {
  const AppEmptyView({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.icon = Icons.inbox_outlined,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: AppSpacing.all(AppSpacing.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.textMuted),
            AppSpacing.verticalLg,
            Text(
              title,
              style: AppTextStyles.titleMedium,
              textAlign: TextAlign.center,
            ),
            AppSpacing.verticalSm,
            Text(
              message,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              AppSpacing.verticalXl,
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Canonical error state with an optional retry action.
class AppErrorView extends StatelessWidget {
  const AppErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: AppSpacing.all(AppSpacing.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              size: 48,
              color: AppColors.danger,
            ),
            AppSpacing.verticalLg,
            Text(
              message,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              AppSpacing.verticalXl,
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(AppLocalizations.of(context).retry),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Repeatable skeleton list for first loads.
///
/// Renders [count] placeholder rows built by [itemBuilder] with a localized
/// "loading" announcement, so list pages keep their shape while data arrives
/// instead of flashing a bare spinner. Individual blocks stay out of the
/// semantics tree (see [SkeletonBlock]).
class SkeletonList extends StatelessWidget {
  const SkeletonList({
    super.key,
    required this.itemBuilder,
    this.count = 6,
    this.spacing = AppSpacing.md,
  });

  final Widget Function(BuildContext context, int index) itemBuilder;
  final int count;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).loading,
      child: ExcludeSemantics(
        child: ListView.separated(
          padding: AppSpacing.all(AppSpacing.lg),
          itemCount: count,
          separatorBuilder: (context, index) => SizedBox(height: spacing),
          itemBuilder: itemBuilder,
        ),
      ),
    );
  }
}

/// Placeholder shaped like a course card: banner, title and meta lines.
class CourseCardSkeleton extends StatelessWidget {
  const CourseCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      padding: AppSpacing.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonBlock(height: 64),
          AppSpacing.verticalMd,
          const SkeletonBlock(width: 180, height: 16),
          AppSpacing.verticalSm,
          const SkeletonBlock(width: 120, height: 12),
          const Spacer(),
          const Row(
            children: [
              SkeletonBlock(width: 64, height: 12),
              Spacer(),
              SkeletonBlock(width: 48, height: 12),
            ],
          ),
        ],
      ),
    );
  }
}

/// Placeholder shaped like a leaderboard or notification row.
class ListRowSkeleton extends StatelessWidget {
  const ListRowSkeleton({super.key, this.leadingSize = 44});

  final double leadingSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          SkeletonBlock(width: leadingSize, height: leadingSize, radius: 999),
          AppSpacing.horizontalMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SkeletonBlock(width: 140, height: 14),
                AppSpacing.verticalSm,
                const SkeletonBlock(width: 90, height: 12),
              ],
            ),
          ),
          const SkeletonBlock(width: 48, height: 14),
        ],
      ),
    );
  }
}

/// Single async-state contract for repository-backed pages.
///
/// Collapses the repeated `AsyncValue.when(loading/error/data)` boilerplate
/// into one consistent loading, error, empty and data rendering path.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.value,
    required this.builder,
    required this.loadingMessage,
    required this.errorMessage,
    required this.emptyTitle,
    required this.emptyMessage,
    this.onRetry,
    this.isEmpty,
    this.emptyActionLabel,
    this.onEmptyAction,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final String loadingMessage;
  final String errorMessage;
  final String emptyTitle;
  final String emptyMessage;
  final VoidCallback? onRetry;
  final bool Function(T data)? isEmpty;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => AppLoadingView(message: loadingMessage),
      error: (_, _) => AppErrorView(message: errorMessage, onRetry: onRetry),
      data: (data) {
        if (isEmpty?.call(data) ?? false) {
          return AppEmptyView(
            title: emptyTitle,
            message: emptyMessage,
            actionLabel: emptyActionLabel,
            onAction: onEmptyAction,
          );
        }
        return builder(data);
      },
    );
  }
}
