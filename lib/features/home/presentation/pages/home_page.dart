import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/string_keys.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../widgets/user_header.dart';
import '../widgets/live_progress_header.dart';
import '../widgets/xp_progress_card.dart';
import '../widgets/continue_learning_card.dart';
import '../widgets/stats_card.dart';
import '../widgets/category_card.dart';
import '../widgets/challenge_card.dart';
import '../widgets/lesson_path_widget.dart';
import '../widgets/daily_quests_card.dart';
import 'package:go_router/go_router.dart';
import '../../../courses/presentation/pages/courses_list_page.dart';
import '../../../leaderboard/presentation/pages/leaderboard_page.dart';
import '../../../playground/presentation/pages/playground_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  List<_NavItem> _navItems(AppLocalizations l10n) => [
    _NavItem(Icons.home_rounded, l10n.home, AppColors.primaryGreen, '/home'),
    _NavItem(
      Icons.menu_book_rounded,
      l10n.courses,
      AppColors.primaryBlue,
      '/courses',
    ),
    _NavItem(
      Icons.terminal_rounded,
      l10n.code,
      AppColors.primaryOrange,
      '/playground',
    ),
    _NavItem(
      Icons.leaderboard_rounded,
      l10n.league,
      AppColors.primaryPurple,
      '/leaderboard',
    ),
    _NavItem(
      Icons.person_rounded,
      l10n.profile,
      AppColors.primaryCyan,
      '/profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const LiveProgressHeader(),
          Expanded(child: _buildPage()),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildPage() {
    switch (_currentIndex) {
      case 1:
        return const CoursesListPage();
      case 2:
        return const PlaygroundPage();
      case 3:
        return const LeaderboardPage();
      case 4:
        return const ProfilePage();
      default:
        return _buildHome();
    }
  }

  Widget _buildHome() {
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
              _buildStreakBar(),
              const SizedBox(height: 16),
              const UserHeader(),
              const SizedBox(height: 16),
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
              _buildStatsRow(),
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
              _buildCategoryRow(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStreakBar() {
    final l10n = AppLocalizations.of(context);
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
            l10n.format(StringKeys.dayStreakCount, const [12]),
            style: AppTextStyles.streakCount,
          ),
          const Spacer(),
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
                  l10n.goldLeague,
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

  Widget _buildStatsRow() {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: StatsCard(
            icon: Icons.check_circle_rounded,
            value: '48',
            label: l10n.lessons,
            color: AppColors.primaryGreen,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: StatsCard(
            icon: Icons.local_fire_department_rounded,
            value: '12',
            label: l10n.dayStreak,
            color: AppColors.primaryOrange,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: StatsCard(
            icon: Icons.bolt_rounded,
            value: '2,450',
            label: l10n.totalXp,
            color: AppColors.primaryYellow,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: StatsCard(
            icon: Icons.emoji_events_rounded,
            value: '8',
            label: l10n.badges,
            color: AppColors.primaryPurple,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryRow() {
    final categories = [
      CategoryCard(
        name: 'Flutter',
        icon: Icons.phone_android_rounded,
        color: AppColors.primaryBlue,
        lessonCount: 24,
      ),
      CategoryCard(
        name: 'Python',
        icon: Icons.code_rounded,
        color: AppColors.primaryYellow,
        lessonCount: 18,
      ),
      CategoryCard(
        name: 'Security',
        icon: Icons.security_rounded,
        color: AppColors.primaryGreen,
        lessonCount: 12,
      ),
      CategoryCard(
        name: 'Web Dev',
        icon: Icons.language_rounded,
        color: AppColors.primaryPurple,
        lessonCount: 30,
      ),
      CategoryCard(
        name: 'AI / ML',
        icon: Icons.psychology_rounded,
        color: AppColors.primaryCyan,
        lessonCount: 9,
        isLocked: true,
      ),
    ];

    return SizedBox(
      height: 130,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, index) => categories[index],
      ),
    );
  }

  Widget _buildBottomNav() {
    final items = _navItems(AppLocalizations.of(context));
    return Container(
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
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (index) {
              final isActive = index == _currentIndex;
              final item = items[index];
              return GestureDetector(
                onTap: () {
                  if (index == 0) {
                    setState(() => _currentIndex = 0);
                  } else {
                    GoRouter.of(context).go(item.route);
                  }
                },
                child: Semantics(
                  button: true,
                  selected: isActive,
                  label: item.label,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isActive
                          ? item.color.withValues(alpha: 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.icon,
                          color: isActive ? item.color : AppColors.textMuted,
                          size: 22,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.label,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: isActive ? item.color : AppColors.textMuted,
                            fontSize: 10,
                            fontWeight: isActive
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final Color color;
  final String route;

  const _NavItem(this.icon, this.label, this.color, this.route);
}
