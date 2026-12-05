import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/state/app_providers.dart';
import '../../../../core/localization/string_keys.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/ui/responsive.dart';
import 'package:go_router/go_router.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  List<_Stat> stats(AppLocalizations l10n) => [
    _Stat(
      Icons.check_circle_rounded,
      '48',
      l10n.lessons,
      AppColors.primaryGreen,
    ),
    _Stat(
      Icons.local_fire_department_rounded,
      '12',
      l10n.streak,
      AppColors.primaryOrange,
    ),
    _Stat(Icons.bolt_rounded, '12,450', l10n.totalXp, AppColors.primaryYellow),
    _Stat(
      Icons.emoji_events_rounded,
      '6',
      l10n.badges,
      AppColors.primaryPurple,
    ),
  ];

  List<_SettingItem> settings(AppLocalizations l10n, BuildContext context) => [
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          _buildHeader(),
          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            sliver: SliverToBoxAdapter(child: _buildStatsGrid()),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            sliver: SliverToBoxAdapter(child: _buildXPSection()),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            sliver: SliverToBoxAdapter(child: _buildSettingsSection()),
          ),
          const SliverPadding(
            padding: EdgeInsets.only(bottom: AppSpacing.huge),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _ProfileHeaderDelegate(),
    );
  }

  Widget _buildStatsGrid() {
    final items = stats(AppLocalizations.of(context));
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
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.value,
                    style: AppTextStyles.titleLarge.copyWith(fontSize: 20),
                  ),
                  Text(
                    s.label,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildXPSection() {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.format(StringKeys.levelXp, [7, l10n.seniorDeveloper]),
              style: AppTextStyles.titleMedium.copyWith(fontSize: 17),
            ),
            Text(
              l10n.format(StringKeys.xpOf, ['8,900', '12,000']),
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
            value: 8900 / 12000,
            minHeight: 10,
            backgroundColor: AppColors.cardBorder,
            valueColor: const AlwaysStoppedAnimation(AppColors.primaryBlue),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          l10n.format(StringKeys.nextLevelXp, [l10n.architect, '3,100']),
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }

  Widget _buildSettingsSection() {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.settings,
          style: AppTextStyles.titleMedium.copyWith(fontSize: 17),
        ),
        const SizedBox(height: AppSpacing.md),
        ...settings(l10n, context).map((s) => _SettingRow(setting: s)),
        const SizedBox(height: AppSpacing.lg),
        const _SignOutButton(),
      ],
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
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.cardBorder, width: 1),
      ),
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
    );
  }
}

class _ProfileHeaderDelegate extends SliverPersistentHeaderDelegate {
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final l10n = AppLocalizations.of(context);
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
            child: const Center(
              child: Text(
                'YU',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 32,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text(
            'Alex Rivera',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 24,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.format(StringKeys.levelXp, [7, l10n.seniorDeveloper]),
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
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
                  l10n.format(StringKeys.rankNumber, [42]),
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
      ),
    );
  }

  @override
  double get maxExtent => 260;
  @override
  double get minExtent => 200;
  @override
  bool shouldRebuild(covariant _ProfileHeaderDelegate old) => false;
}
