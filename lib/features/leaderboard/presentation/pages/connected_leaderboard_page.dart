import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/ui/design_system.dart';
import '../../data/leaderboard_dto.dart';
import '../../data/leaderboard_repository.dart';
import '../widgets/leaderboard_row.dart';

class ConnectedLeaderboardPage extends ConsumerStatefulWidget {
  const ConnectedLeaderboardPage({super.key});

  @override
  ConsumerState<ConnectedLeaderboardPage> createState() =>
      _ConnectedLeaderboardPageState();
}

class _ConnectedLeaderboardPageState
    extends ConsumerState<ConnectedLeaderboardPage> {
  LeaderboardPeriod _period = LeaderboardPeriod.weekly;

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(leaderboardProvider(_period));
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                l10n.leaderboard,
                style: AppTextStyles.displayMedium.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.sm),
                itemCount: LeaderboardPeriod.values.length,
                itemBuilder: (context, index) {
                  final period = LeaderboardPeriod.values[index];
                  return ChoiceChip(
                    label: Text(period.label),
                    selected: period == _period,
                    onSelected: (_) => setState(() => _period = period),
                    selectedColor: AppColors.primaryBlue,
                    backgroundColor: AppColors.surface,
                  );
                },
              ),
            ),
            Expanded(
              child: AsyncView(
                value: entriesAsync,
                loadingMessage: l10n.loadingRanks,
                errorMessage: l10n.errorMessage,
                emptyTitle: l10n.noRanks,
                emptyMessage: l10n.completeLessonForRank,
                onRetry: () {
                  ref.read(leaderboardRepositoryProvider).invalidate();
                  ref.invalidate(leaderboardProvider(_period));
                },
                isEmpty: (entries) => entries.isEmpty,
                builder: (entries) => ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: entries.length,
                  itemBuilder: (context, index) =>
                      LeaderboardRow(entry: entries[index]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
