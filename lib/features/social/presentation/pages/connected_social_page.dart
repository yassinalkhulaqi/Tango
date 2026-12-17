import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/string_keys.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/ui/design_system.dart';
import '../../data/social_repository.dart';
import '../../data/social_dto.dart';

class ConnectedSocialPage extends ConsumerWidget {
  const ConnectedSocialPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsAsync = ref.watch(socialPostsProvider);
    final friendsAsync = ref.watch(socialFriendsProvider);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: DefaultTabController(
          length: 2,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  l10n.community,
                  style: AppTextStyles.displayMedium.copyWith(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TabBar(
                tabs: [
                  Tab(text: l10n.activity),
                  Tab(text: l10n.friends),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    AsyncView<List<SocialPost>>(
                      value: postsAsync,
                      loadingMessage: l10n.loading,
                      errorMessage: l10n.errorMessage,
                      emptyTitle: l10n.noActivity,
                      emptyMessage: l10n.shareFirstAchievement,
                      onRetry: () {
                        ref.read(socialRepositoryProvider).invalidate();
                        ref.invalidate(socialPostsProvider);
                      },
                      isEmpty: (posts) => posts.isEmpty,
                      builder: (posts) => ListView.builder(
                        itemCount: posts.length,
                        itemBuilder: (context, index) =>
                            _PostTile(post: posts[index]),
                      ),
                    ),
                    AsyncView<List<Friend>>(
                      value: friendsAsync,
                      loadingMessage: l10n.loading,
                      errorMessage: l10n.errorMessage,
                      emptyTitle: l10n.noFriends,
                      emptyMessage: l10n.inviteFriend,
                      onRetry: () {
                        ref.read(socialRepositoryProvider).invalidate();
                        ref.invalidate(socialFriendsProvider);
                      },
                      isEmpty: (friends) => friends.isEmpty,
                      builder: (friends) => ListView.builder(
                        itemCount: friends.length,
                        itemBuilder: (context, index) =>
                            _FriendTile(friend: friends[index]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PostTile extends ConsumerWidget {
  const _PostTile({required this.post});

  final SocialPost post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsetsDirectional.only(
        start: AppSpacing.lg,
        top: AppSpacing.sm,
        end: AppSpacing.lg,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  post.author.name,
                  style: AppTextStyles.labelLarge.copyWith(
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: l10n.report,
                color: AppColors.surface,
                icon: const Icon(
                  Icons.more_horiz,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                onSelected: (value) async {
                  final repository = ref.read(socialRepositoryProvider);
                  final ok = value == 'report'
                      ? await repository.report(
                          targetType: 'POST',
                          targetId: post.id,
                          reason: 'INAPPROPRIATE',
                        )
                      : await repository.blockUser(post.author.id);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? (value == 'report'
                                  ? l10n.reportSubmitted
                                  : l10n.userBlocked)
                            : l10n.errorMessage,
                      ),
                      backgroundColor: ok
                          ? AppColors.primaryGreen
                          : AppColors.primaryRed,
                    ),
                  );
                },
                itemBuilder: (context) => [
                  PopupMenuItem(value: 'report', child: Text(l10n.reportPost)),
                  PopupMenuItem(value: 'block', child: Text(l10n.blockUser)),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(post.body, style: AppTextStyles.bodyMedium),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Semantics(
                button: true,
                label: post.likedByMe
                    ? AppLocalizations.of(context).unlike
                    : AppLocalizations.of(context).like,
                child: IconButton(
                  tooltip: post.likedByMe
                      ? AppLocalizations.of(context).unlike
                      : AppLocalizations.of(context).like,
                  icon: Icon(
                    post.likedByMe ? Icons.favorite : Icons.favorite_border,
                    color: post.likedByMe ? Colors.pink : AppColors.textMuted,
                    size: 20,
                  ),
                  onPressed: () => ref
                      .read(socialRepositoryProvider)
                      .toggleLike(post.id, post.likedByMe),
                ),
              ),
              Text('${post.likes}', style: AppTextStyles.labelSmall),
              const SizedBox(width: AppSpacing.md),
              Icon(
                Icons.comment_outlined,
                size: 18,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Text('${post.comments}', style: AppTextStyles.labelSmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _FriendTile extends ConsumerWidget {
  const _FriendTile({required this.friend});

  final Friend friend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppColors.surfaceLight,
        child: Text(
          friend.user.initials,
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.primaryBlue,
          ),
        ),
      ),
      title: Text(friend.user.name, style: AppTextStyles.labelLarge),
      subtitle: Text(
        AppLocalizations.of(
          context,
        ).format(StringKeys.levelXp, [friend.user.level, friend.user.xp]),
        style: AppTextStyles.labelSmall.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            friend.online ? Icons.circle : Icons.circle_outlined,
            color: friend.online ? AppColors.primaryGreen : AppColors.textMuted,
            size: 12,
          ),
          IconButton(
            tooltip: l10n.blockUser,
            icon: const Icon(Icons.block, size: 18, color: AppColors.textMuted),
            onPressed: () async {
              final ok = await ref
                  .read(socialRepositoryProvider)
                  .blockUser(friend.user.id);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(ok ? l10n.userBlocked : l10n.errorMessage),
                  backgroundColor: ok
                      ? AppColors.primaryGreen
                      : AppColors.primaryRed,
                ),
              );
              if (ok) ref.invalidate(socialFriendsProvider);
            },
          ),
        ],
      ),
    );
  }
}
