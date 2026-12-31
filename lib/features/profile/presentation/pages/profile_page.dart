import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/media_url.dart';
import '../../../../core/localization/string_keys.dart';
import '../../../../core/state/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/ui/responsive.dart';
import '../../../achievements/data/achievements_repository.dart';
import '../../../progress/data/progress_repository.dart';
import '../../../progress/domain/progress_math.dart';
import '../../data/avatar_picker.dart';
import '../../data/user_repository.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  static String _thousands(int value) => value.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]},',
  );

  List<_Stat> _stats(
    AppLocalizations l10n, {
    required int lessons,
    required int streak,
    required int xp,
    required int badges,
  }) => [
    _Stat(
      Icons.check_circle_rounded,
      '$lessons',
      l10n.lessons,
      AppColors.primaryGreen,
    ),
    _Stat(
      Icons.local_fire_department_rounded,
      '$streak',
      l10n.streak,
      AppColors.primaryOrange,
    ),
    _Stat(
      Icons.bolt_rounded,
      _thousands(xp),
      l10n.totalXp,
      AppColors.primaryYellow,
    ),
    _Stat(
      Icons.emoji_events_rounded,
      '$badges',
      l10n.badges,
      AppColors.primaryPurple,
    ),
  ];

  List<_SettingItem> _settings(
    AppLocalizations l10n,
    BuildContext context, {
    String? role,
  }) => [
    if (role == 'ADMIN' || role == 'MODERATOR')
      _SettingItem(
        Icons.admin_panel_settings_rounded,
        l10n.adminConsole,
        l10n.adminConsoleSubtitle,
        false,
        onTap: () => GoRouter.of(context).go('/admin'),
      ),
    _SettingItem(
      Icons.notifications_rounded,
      l10n.notifications,
      l10n.getStreakReminders,
      true,
      onTap: () => GoRouter.of(context).go('/notifications'),
    ),
    _SettingItem(
      Icons.dark_mode_rounded,
      l10n.darkMode,
      l10n.codeBroDarkOnly,
      false,
      onTap: () => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.codeBroDarkOnly))),
    ),
    _SettingItem(
      Icons.shield_rounded,
      l10n.securityCenter,
      l10n.securitySubtitle,
      false,
      onTap: () => GoRouter.of(context).go('/security'),
    ),
    _SettingItem(
      Icons.psychology_alt_rounded,
      AppLocalizations.of(context).reviewTitle,
      AppLocalizations.of(context).reviewEmptyMessage,
      false,
      onTap: () => GoRouter.of(context).go('/review'),
    ),
    _SettingItem(
      Icons.language_rounded,
      l10n.language,
      l10n.languageNativeName,
      false,
      onTap: () => GoRouter.of(context).go('/language'),
    ),
    _SettingItem(
      Icons.help_outline_rounded,
      l10n.helpSupport,
      l10n.contactTeam,
      false,
      onTap: () => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.contactTeam))),
    ),
  ];

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(meProvider);
    ref.invalidate(homeDashboardProvider);
    ref.invalidate(badgesProvider);
    await Future.wait([
      ref.read(meProvider.future),
      ref.read(homeDashboardProvider.future),
      ref.read(badgesProvider.future),
    ]).catchError((_) => <Object>[]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final me = ref.watch(meProvider);
    final dashboard = ref.watch(homeDashboardProvider);
    final badges = ref.watch(badgesProvider);

    final user = me.value;
    final progress = dashboard.value?.progress;
    final xp = progress?.xp ?? user?.xp ?? 0;
    final level = progress?.level ?? user?.level ?? 1;
    final streak = progress?.streak ?? user?.streakCount ?? 0;
    final lessons = progress?.lessonsCompleted ?? 0;
    final rank = progress?.rank;
    final badgeCount =
        badges.value?.where((badge) => badge.unlocked).length ?? 0;
    final hasError = me.hasError || dashboard.hasError;
    final avatarUrl = absoluteMediaUrl(
      ref.watch(apiBaseUrlProvider),
      user?.avatarUrl,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildHeader(
              l10n,
              user,
              level,
              rank,
              avatarUrl: avatarUrl,
              onAvatarTap: () => _pickAvatar(context, ref),
            ),
            if (hasError)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: _SyncWarning(onRetry: () => _refresh(ref)),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              sliver: SliverToBoxAdapter(
                child: _buildStatsGrid(
                  l10n,
                  lessons: lessons,
                  streak: streak,
                  xp: xp,
                  badges: badgeCount,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              sliver: SliverToBoxAdapter(child: _buildXPSection(l10n, xp)),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              sliver: SliverToBoxAdapter(
                child: _buildSettingsSection(l10n, context, role: user?.role),
              ),
            ),
            const SliverPadding(
              padding: EdgeInsets.only(bottom: AppSpacing.huge),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    AppLocalizations l10n,
    UserProfile? user,
    int level,
    int? rank, {
    required String? avatarUrl,
    required VoidCallback onAvatarTap,
  }) {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _ProfileHeaderDelegate(
        l10n: l10n,
        name: user?.displayName ?? l10n.profile,
        initials: user?.initials ?? '?',
        avatarUrl: avatarUrl,
        level: level,
        rank: rank,
        onAvatarTap: onAvatarTap,
      ),
    );
  }

  Future<void> _pickAvatar(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final picked = await ref.read(avatarPickerProvider).pick();
    if (picked == null) return;
    try {
      await ref
          .read(userRepositoryProvider)
          .uploadAvatar(bytes: picked.bytes, filename: picked.filename);
      ref.invalidate(meProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.avatarUpdated),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    } on ApiException {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.avatarUploadFailed),
            backgroundColor: AppColors.primaryRed,
          ),
        );
      }
    }
  }

  Widget _buildStatsGrid(
    AppLocalizations l10n, {
    required int lessons,
    required int streak,
    required int xp,
    required int badges,
  }) {
    final items = _stats(
      l10n,
      lessons: lessons,
      streak: streak,
      xp: xp,
      badges: badges,
    );
    return ResponsiveGrid.builder(
      padding: EdgeInsets.zero,
      itemCount: items.length,
      childAspectRatio: 2.2,
      crossAxisSpacing: AppSpacing.md,
      mainAxisSpacing: AppSpacing.md,
      itemBuilder: (context, index) {
        final s = items[index];
        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.circular(AppRadius.xl),
            border: Border.all(color: AppColors.cardBorder, width: 1),
            boxShadow: [AppShadows.soft],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: s.color.withValues(alpha: 0.15),
                  borderRadius: AppRadius.circular(AppRadius.md),
                ),
                child: Center(child: Icon(s.icon, color: s.color, size: 22)),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.value,
                      style: AppTextStyles.titleLarge.copyWith(fontSize: 18),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      s.label,
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildXPSection(AppLocalizations l10n, int xp) {
    final level = ProgressMath.levelFromXp(xp);
    final into = ProgressMath.xpIntoLevel(xp);
    final needed = ProgressMath.xpNeededForNextLevel(xp);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${l10n.level} $level',
              style: AppTextStyles.titleMedium.copyWith(fontSize: 17),
            ),
            Text(
              l10n.format(StringKeys.xpOf, ['$into', '$needed']),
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
            value: ProgressMath.levelProgress(xp),
            minHeight: 10,
            backgroundColor: AppColors.cardBorder,
            valueColor: const AlwaysStoppedAnimation(AppColors.primaryBlue),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          l10n.format(StringKeys.nextLevelXp, [
            '${level + 1}',
            '${needed - into}',
          ]),
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }

  Widget _buildSettingsSection(
    AppLocalizations l10n,
    BuildContext context, {
    String? role,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.settings,
          style: AppTextStyles.titleMedium.copyWith(fontSize: 17),
        ),
        const SizedBox(height: AppSpacing.md),
        ..._settings(
          l10n,
          context,
          role: role,
        ).map((s) => _SettingRow(setting: s)),
        const SizedBox(height: AppSpacing.lg),
        const _SignOutButton(),
      ],
    );
  }
}

class _SyncWarning extends StatelessWidget {
  const _SyncWarning({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded, color: AppColors.textMuted),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              l10n.errorMessage,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: Text(l10n.retry)),
        ],
      ),
    );
  }
}

class _SignOutButton extends ConsumerWidget {
  const _SignOutButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: () async {
          await ref.read(sessionProvider.notifier).signOut();
          if (context.mounted) context.go('/login');
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.pink,
          side: const BorderSide(color: AppColors.pink, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.circular(AppRadius.xl),
          ),
        ),
        child: Text(
          l10n.signOut,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
    );
  }
}

class _Stat {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  _Stat(this.icon, this.value, this.label, this.color);
}

class _SettingItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback? onTap;
  _SettingItem(
    this.icon,
    this.title,
    this.subtitle,
    this.enabled, {
    this.onTap,
  });
}

class _SettingRow extends StatelessWidget {
  final _SettingItem setting;
  const _SettingRow({required this.setting});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.circular(AppRadius.lg),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          leading: Icon(setting.icon, color: AppColors.textSecondary, size: 22),
          title: Text(
            setting.title,
            style: AppTextStyles.bodyLarge.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          subtitle: Text(
            setting.subtitle,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textMuted,
              fontSize: 12,
            ),
          ),
          trailing: setting.enabled
              ? Switch(
                  value: true,
                  onChanged: (_) {},
                  activeThumbColor: AppColors.primaryBlue,
                )
              : const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
          onTap: setting.onTap,
        ),
      ),
    );
  }
}

class _ProfileHeaderDelegate extends SliverPersistentHeaderDelegate {
  _ProfileHeaderDelegate({
    required this.l10n,
    required this.name,
    required this.initials,
    required this.avatarUrl,
    required this.level,
    required this.rank,
    required this.onAvatarTap,
  });

  final AppLocalizations l10n;
  final String name;
  final String initials;
  final String? avatarUrl;
  final int level;
  final int? rank;
  final VoidCallback onAvatarTap;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF070A0F), Color(0xFF0C111A)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        children: [
          Semantics(
            button: true,
            label: l10n.changeAvatar,
            child: GestureDetector(
              onTap: onAvatarTap,
              child: Stack(
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      shape: BoxShape.circle,
                      boxShadow: [
                        AppShadows.glow(AppColors.primaryBlue, blurRadius: 40),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Center(
                      child: avatarUrl == null || avatarUrl!.isEmpty
                          ? Text(
                              initials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 32,
                              ),
                            )
                          : Image.network(
                              avatarUrl!,
                              fit: BoxFit.cover,
                              width: 88,
                              height: 88,
                              errorBuilder: (_, _, _) => Text(
                                initials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 32,
                                ),
                              ),
                            ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryBlue,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.photo_camera_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 24,
            ),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${l10n.level} $level',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          if (rank != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.15),
                    borderRadius: AppRadius.circular(AppRadius.xxl),
                    border: Border.all(color: AppColors.primaryBlue, width: 1),
                  ),
                  child: Text(
                    l10n.format(StringKeys.rankNumber, [rank]),
                    style: const TextStyle(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  double get maxExtent => 260;
  @override
  double get minExtent => 200;
  @override
  bool shouldRebuild(covariant _ProfileHeaderDelegate old) =>
      old.name != name ||
      old.initials != initials ||
      old.avatarUrl != avatarUrl ||
      old.level != level ||
      old.rank != rank ||
      old.l10n != l10n;
}
