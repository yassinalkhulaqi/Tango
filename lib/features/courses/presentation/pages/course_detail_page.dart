import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../data/course_catalog_repository.dart';
import '../../domain/course_model.dart';
import '../widgets/lesson_item.dart';

class CourseDetailPage extends ConsumerWidget {
  final Course course;

  /// Optional navigation override (used by widget tests). When null the page
  /// navigates to the real `/lesson/:id` route.
  final void Function(String lessonId)? onOpenLesson;

  const CourseDetailPage({super.key, required this.course, this.onOpenLesson});

  void _openLesson(BuildContext context, String lessonId) {
    final override = onOpenLesson;
    if (override != null) {
      override(lessonId);
      return;
    }
    context.push('/lesson/$lessonId');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Courses from the list endpoint carry no embedded lessons; load the
    // ordered curriculum from the course's slug.
    final hasEmbedded = course.lessons.isNotEmpty;
    final curriculum = hasEmbedded
        ? null
        : ref.watch(courseLessonsProvider(course.slugOrId));
    final curriculumLessons = curriculum?.value ?? const <Lesson>[];
    final lessons = hasEmbedded ? course.lessons : curriculumLessons;
    final effectiveCount = course.lessonCount > 0
        ? course.lessonCount
        : lessons.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(context),
          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            sliver: SliverToBoxAdapter(
              child: _buildHeader(
                context,
                effectiveCount,
                lessons.isEmpty ? null : lessons.first.id,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            sliver: SliverToBoxAdapter(
              child: _buildProgressSection(context, effectiveCount),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            sliver: SliverToBoxAdapter(
              child: _buildLessonsSection(
                context,
                ref,
                lessons: lessons,
                curriculum: curriculum,
              ),
            ),
          ),
          const SliverPadding(
            padding: EdgeInsets.only(bottom: AppSpacing.huge),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 220,
      floating: false,
      pinned: true,
      stretch: true,
      backgroundColor: AppColors.surface,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.all(AppSpacing.lg),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              course.title,
              style: AppTextStyles.titleLarge.copyWith(fontSize: 20),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              course.category,
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.primaryBlue,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ],
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: course.isLocked
                ? const LinearGradient(
                    colors: [Color(0xFF1E293B), Color(0xFF0F141C)],
                  )
                : LinearGradient(
                    colors: [
                      AppColors.primaryBlue.withValues(alpha: 0.25),
                      AppColors.surface,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
          ),
          child: Center(
            child: Icon(
              _iconForCategory(course.category),
              size: 80,
              color: course.isLocked
                  ? AppColors.textMuted
                  : AppColors.primaryBlue,
            ),
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(
            Icons.bookmark_border_rounded,
            color: AppColors.textSecondary,
          ),
          tooltip: AppLocalizations.of(context).bookmarkCourse,
          onPressed: () {},
        ),
      ],
    );
  }

  Widget _buildHeader(
    BuildContext context,
    int effectiveCount,
    String? firstLessonId,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          course.subtitle,
          style: AppTextStyles.bodyLarge.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            _buildStatChip('$effectiveCount lessons', Icons.menu_book_rounded),
            const SizedBox(width: AppSpacing.sm),
            _buildStatChip('+${effectiveCount * 20} XP', Icons.bolt_rounded),
            const SizedBox(width: AppSpacing.sm),
            _buildStatChip('Beginner', Icons.school_rounded),
          ],
        ),
        if (course.isLocked) ...[
          const SizedBox(height: AppSpacing.lg),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.cardBorder.withValues(alpha: 0.5),
              borderRadius: AppRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.cardBorder, width: 1),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Locked — ${course.unlockRequirement}',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: firstLessonId != null
                  ? () => _openLesson(context, firstLessonId)
                  : null,
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              label: const Text(
                'Start Learning',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shadowColor: AppColors.primaryBlue.withValues(alpha: 0.5),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.circular(AppRadius.xl),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStatChip(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: AppRadius.circular(AppRadius.xxl),
        border: Border.all(color: AppColors.cardBorder, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.primaryBlue, size: 16),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTextStyles.labelMedium.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 12,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressSection(BuildContext context, int totalLessons) {
    final completed = course.progress.round();
    final ratio = totalLessons <= 0
        ? 0.0
        : (course.progress / totalLessons).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your Progress',
          style: AppTextStyles.titleMedium.copyWith(fontSize: 17),
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: AppRadius.circular(AppRadius.md),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: AppColors.cardBorder,
            valueColor: const AlwaysStoppedAnimation(AppColors.primaryBlue),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$completed / $totalLessons',
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            Text(
              '${(ratio * 100).round()}%',
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.primaryBlue,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLessonsSection(
    BuildContext context,
    WidgetRef ref, {
    required List<Lesson> lessons,
    required AsyncValue<List<Lesson>>? curriculum,
  }) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.lessons,
              style: AppTextStyles.titleMedium.copyWith(fontSize: 17),
            ),
            Text(
              '${lessons.length} ${l10n.lessons.toLowerCase()}',
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (lessons.isNotEmpty)
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: lessons.length,
            itemBuilder: (context, index) {
              return LessonItem(
                lesson: lessons[index],
                index: index,
                onTap: () => _openLesson(context, lessons[index].id),
              );
            },
          )
        else if (curriculum?.isLoading ?? false)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (curriculum?.hasError ?? false)
          _CurriculumError(
            onRetry: () =>
                ref.invalidate(courseLessonsProvider(course.slugOrId)),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Text(
              l10n.noQuestions,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }

  IconData _iconForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'flutter':
        return Icons.phone_android_rounded;
      case 'python':
        return Icons.code_rounded;
      case 'security':
        return Icons.security_rounded;
      case 'web dev':
      case 'webdev':
        return Icons.language_rounded;
      case 'ai / ml':
      case 'ai/ml':
        return Icons.psychology_rounded;
      default:
        return Icons.menu_book_rounded;
    }
  }
}

class _CurriculumError extends StatelessWidget {
  final VoidCallback onRetry;
  const _CurriculumError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        children: [
          Text(
            l10n.errorMessage,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(l10n.retry),
          ),
        ],
      ),
    );
  }
}
