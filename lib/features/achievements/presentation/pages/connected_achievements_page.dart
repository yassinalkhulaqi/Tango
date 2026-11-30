import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/string_keys.dart';
import '../../../a11y/presentation/widgets/accessible_widgets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/ui/design_system.dart' hide AchievementCard;
import '../../data/achievements_repository.dart';
import '../widgets/achievement_card.dart';

class ConnectedAchievementsPage extends ConsumerWidget {
  const ConnectedAchievementsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badgesAsync = ref.watch(badgesProvider);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.achievementsTitle,
                      style: AppTextStyles.displayMedium.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  AccessibleIconButton(
                    label: l10n.checkNewBadges,
                    color: AppColors.primaryBlue,
                    onPressed: () async {
                      await ref.read(achievementsRepositoryProvider).evaluate();
                      ref.read(achievementsRepositoryProvider).invalidate();
                      ref.invalidate(badgesProvider);
                    },
                    icon: Icons.refresh_rounded,
                  ),
                ],
              ),
            ),
            Expanded(
              child: badgesAsync.when(
                loading: () => AppLoadingView(message: l10n.loadingBadges),
                error: (_, _) => AppErrorView(
                  message: l10n.errorMessage,
                  onRetry: () {
                    ref.read(achievementsRepositoryProvider).invalidate();
                    ref.invalidate(badgesProvider);
                  },
                ),
                data: (badges) {
                  if (badges.isEmpty) {
                    return AppEmptyView(
                      title: l10n.noBadges,
                      message: l10n.keepLearningBadge,
                    );
                  }
                  final unlocked = badges.where((b) => b.unlocked).length;
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: Row(
                          children: [
                            Text(
                              l10n.format(StringKeys.ofUnlocked, [
                                unlocked,
                                badges.length,
                              ]),
                              style: AppTextStyles.labelMedium.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Expanded(
                        child: GridView.builder(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                childAspectRatio: 1,
                                crossAxisSpacing: AppSpacing.md,
                                mainAxisSpacing: AppSpacing.md,
                              ),
                          itemCount: badges.length,
                          itemBuilder: (context, index) =>
                              AchievementCard(achievement: badges[index]),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
