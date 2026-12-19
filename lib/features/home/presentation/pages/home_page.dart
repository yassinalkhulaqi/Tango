import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/string_keys.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../courses/data/course_catalog_repository.dart';
import '../../../progress/data/progress_repository.dart';
import '../../../authentication/presentation/widgets/email_verification_banner.dart';
import '../widgets/user_header.dart';
import '../widgets/live_progress_header.dart';
import '../widgets/xp_progress_card.dart';
import '../widgets/continue_learning_card.dart';
import '../widgets/stats_card.dart';
import '../widgets/category_card.dart';
import '../widgets/challenge_card.dart';
import '../widgets/lesson_path_widget.dart';
import '../widgets/daily_quests_card.dart';

const List<IconData> _categoryIcons = <IconData>[
  Icons.code_rounded,
  Icons.phone_android_rounded,
  Icons.language_rounded,
  Icons.security_rounded,
  Icons.psychology_rounded,
];

const List<Color> _categoryColors = <Color>[
  AppColors.primaryBlue,
  AppColors.primaryYellow,
  AppColors.primaryPurple,
  AppColors.primaryGreen,
  AppColors.primaryCyan,
];

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const LiveProgressHeader(),
          Expanded(child: _buildHome(context, ref)),
        ],
      ),
    );
  }

  Widget _buildHome(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              // Top streak bar (Duolingo-style)
              _buildStreakBar(context, ref),
              const SizedBox(height: 16),
              const UserHeader(),
              const SizedBox(height: 12),
              const EmailVerificationBanner(),
              const XPProgressCard(),
              const SizedBox(height: 24),
              // Section: Learning Path
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l10n.yourPath, style: AppTextStyles.titleMedium),
                  Text(
                    l10n.seeAll,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const LessonPathWidget(),
              const SizedBox(height: 24),
              // Section: Continue Learning
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l10n.continueLabel, style: AppTextStyles.titleMedium),
                  Text(
                    l10n.myCourses,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const ContinueLearningCard(),
              const SizedBox(height: 24),
              // Section: Daily Quests
              Text(l10n.dailyQuests, style: AppTextStyles.titleMedium),
              const SizedBox(height: 12),
              const DailyQuestsCard(),
              const SizedBox(height: 24),
              // Section: Challenge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l10n.challenge, style: AppTextStyles.titleMedium),
                  Text(
                    '+50 XP',
                    style: AppTextStyles.xpAmount.copyWith(fontSize: 14),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const ChallengeCard(),
              const SizedBox(height: 24),
              // Section: Stats
              Text(l10n.yourStats, style: AppTextStyles.titleMedium),
              const SizedBox(height: 12),
              _buildStatsRow(context, ref),
              const SizedBox(height: 24),
              // Section: Categories
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l10n.explore, style: AppTextStyles.titleMedium),
                  Text(
                    l10n.seeAll,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildCategoryRow(context, ref),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStreakBar(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final dashboard = ref.watch(homeDashboardProvider).value;
    final streak = dashboard?.streak.current ?? dashboard?.progress.streak ?? 0;
    final rank = dashboard?.progress.rank;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryOrange.withValues(alpha: 0.1),
            AppColors.primaryYellow.withValues(alpha: 0.05),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryOrange.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primaryOrange.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: AppColors.primaryOrange,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            l10n.format(StringKeys.dayStreakCount, [streak]),
            style: AppTextStyles.streakCount,
          ),
          const Spacer(),
          IconButton(
            tooltip: l10n.search,
            icon: const Icon(
              Icons.search_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
            onPressed: () => context.go('/search'),
          ),
          if (rank != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryPurple.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.emoji_events_rounded,
                    color: AppColors.primaryPurple,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    l10n.format(StringKeys.rankNumber, [rank]),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.primaryPurple,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final progress = ref.watch(homeDashboardProvider).value?.progress;
    return Row(
      children: [
        Expanded(
          child: StatsCard(
            icon: Icons.check_circle_rounded,
            value: '${progress?.lessonsCompleted ?? 0}',
            label: l10n.lessons,
            color: AppColors.primaryGreen,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: StatsCard(
            icon: Icons.local_fire_department_rounded,
            value: '${progress?.streak ?? 0}',
            label: l10n.dayStreak,
            color: AppColors.primaryOrange,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: StatsCard(
            icon: Icons.bolt_rounded,
            value: _thousands(progress?.xp ?? 0),
            label: l10n.totalXp,
            color: AppColors.primaryYellow,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: StatsCard(
            icon: Icons.quiz_rounded,
            value: '${progress?.quizzesPassed ?? 0}',
            label: l10n.quizzes,
            color: AppColors.primaryPurple,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryRow(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final categories =
        ref.watch(courseCategoriesProvider).value ?? const <CourseCategory>[];
    if (categories.isEmpty) return const SizedBox.shrink();

    final cards = <Widget>[
      for (var i = 0; i < categories.length && i < 5; i++)
        CategoryCard(
          name: categories[i].name,
          icon: _categoryIcons[i % _categoryIcons.length],
          color: _categoryColors[i % _categoryColors.length],
          subtitle: '${categories[i].courseCount} ${l10n.courses}',
        ),
    ];

    return SizedBox(
      height: 130,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cards.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, index) => cards[index],
      ),
    );
  }

  String _thousands(int value) => value.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]},',
  );
}
