import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/localized_widgets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/observability/error_reporting.dart';
import '../../../../core/state/app_providers.dart';
import '../../../../core/ui/design_system.dart';
import '../../../authentication/presentation/controllers/mfa_controller.dart';
import '../../../authentication/presentation/controllers/email_verification_controller.dart';
import '../../data/security_repository.dart';

class SecuritySettingsPage extends ConsumerStatefulWidget {
  const SecuritySettingsPage({super.key});

  @override
  ConsumerState<SecuritySettingsPage> createState() =>
      _SecuritySettingsPageState();
}

class _SecuritySettingsPageState extends ConsumerState<SecuritySettingsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(mfaControllerProvider.notifier).refresh();
        ref.read(emailVerificationControllerProvider.notifier).load();
      }
    });
  }

  Future<void> _toggleTwoFactor(bool enabled) async {
    if (enabled) {
      GoRouter.of(context).go('/mfa/setup');
      return;
    }
    final l10n = AppLocalizations.of(context);
    final codeController = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(l10n.disableTwoFactor),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.verificationInstructions,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: codeController,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: InputDecoration(
                labelText: l10n.verificationCode,
                counterText: '',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(codeController.text.trim()),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    codeController.dispose();
    if (code == null || code.isEmpty || !mounted) return;
    await ref.read(mfaControllerProvider.notifier).disable(code);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.twoFactorDisabled),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
  }

  Future<void> _stepUpBeforePassword() async {
    final method = await StepUpDialog.show(context: context);
    if (method == null || !mounted) return;
    GoRouter.of(context).go('/change-password');
  }

  Future<void> _exportData() async {
    final l10n = AppLocalizations.of(context);
    try {
      final data = await ref.read(securityRepositoryProvider).exportData();
      await Clipboard.setData(
        ClipboardData(text: const JsonEncoder.withIndent('  ').convert(data)),
      );
      if (mounted) _showSnack(l10n.dataExported);
    } on ApiException catch (error) {
      if (mounted) _showSnack(error.message);
    }
  }

  Future<void> _deleteAccount() async {
    final l10n = AppLocalizations.of(context);
    final passwordController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(l10n.deleteAccount),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.deleteAccountSubtitle,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: InputDecoration(labelText: l10n.password),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    final password = passwordController.text;
    passwordController.dispose();
    if (confirmed != true || password.isEmpty || !mounted) return;
    try {
      await ref
          .read(securityRepositoryProvider)
          .deleteAccount(password: password);
      await ref.read(sessionProvider.notifier).signOut();
      if (mounted) {
        _showSnack(l10n.accountDeleted);
        GoRouter.of(context).go('/login');
      }
    } on ApiException catch (error) {
      if (mounted) _showSnack(error.message);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.primaryBlue),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(mfaControllerProvider);
    final emailState = ref.watch(emailVerificationControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: LocalizedText((strings) => strings.securityCenter),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: SecurityTokens.info.withValues(alpha: 0.12),
                      borderRadius: AppRadius.circular(AppRadius.lg),
                    ),
                    child: const Icon(
                      Icons.shield_rounded,
                      color: SecurityTokens.info,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.securityCenter,
                          style: AppTextStyles.titleLarge.copyWith(
                            fontSize: 22,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.securitySubtitle,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              _SecurityTile(
                icon: Icons.verified_user_rounded,
                title: l10n.twoFactorAuth,
                subtitle: state.enabled
                    ? l10n.twoFactorEnabled
                    : l10n.twoFactorDisabled,
                trailing: SecurityStatusChip(enabled: state.enabled),
                onTap: () => _toggleTwoFactor(state.enabled),
              ),
              _SecurityTile(
                icon: Icons.bug_report_rounded,
                title: l10n.crashReporting,
                subtitle: l10n.crashReportingSubtitle,
                trailing: Switch(
                  value: ref.watch(errorReportingProvider).enabled,
                  activeThumbColor: AppColors.primaryBlue,
                  onChanged: (value) async {
                    final store = await ref.read(preferencesProvider.future);
                    await store.setBool(errorReportingPreferenceKey, value);
                    if (mounted) {
                      ref.read(errorReportingProvider).setEnabled(value);
                    }
                  },
                ),
              ),
              _SecurityTile(
                icon: Icons.key_rounded,
                title: l10n.recoveryCodesTitle,
                subtitle: l10n.recoveryCodesInstructions,
                onTap: () => GoRouter.of(context).go('/mfa/recovery'),
              ),
              _SecurityTile(
                icon: Icons.mark_email_read_rounded,
                title: l10n.verifyEmailTitle,
                subtitle: emailState.verified == true
                    ? l10n.emailVerifiedMessage
                    : l10n.emailNotVerified,
                trailing: Icon(
                  emailState.verified == true
                      ? Icons.verified_rounded
                      : Icons.error_outline_rounded,
                  color: emailState.verified == true
                      ? AppColors.primaryGreen
                      : AppColors.primaryYellow,
                ),
                onTap: () => GoRouter.of(context).go('/verify-email'),
              ),
              _SecurityTile(
                icon: Icons.devices_rounded,
                title: l10n.trustedDevices,
                subtitle: l10n.trustedDevicesSubtitle,
                onTap: () => GoRouter.of(context).go('/trusted-devices'),
              ),
              _SecurityTile(
                icon: Icons.lock_reset_rounded,
                title: l10n.changePassword,
                subtitle: l10n.changePasswordSubtitle,
                onTap: _stepUpBeforePassword,
              ),
              _SecurityTile(
                icon: Icons.download_rounded,
                title: l10n.exportData,
                subtitle: l10n.exportDataSubtitle,
                onTap: _exportData,
              ),
              _SecurityTile(
                icon: Icons.delete_forever_rounded,
                title: l10n.deleteAccount,
                subtitle: l10n.deleteAccountSubtitle,
                onTap: _deleteAccount,
              ),
              _SecurityTile(
                icon: Icons.privacy_tip_rounded,
                title: l10n.privacyPolicy,
                subtitle: l10n.privacyPolicySubtitle,
                onTap: () => GoRouter.of(context).go('/privacy'),
              ),
              _SecurityTile(
                icon: Icons.description_rounded,
                title: l10n.termsOfService,
                subtitle: l10n.termsOfServiceSubtitle,
                onTap: () => GoRouter.of(context).go('/terms'),
              ),
              _SecurityTile(
                icon: Icons.language_rounded,
                title: l10n.languageSettings,
                subtitle: l10n.languageNativeName,
                onTap: () => GoRouter.of(context).go('/language'),
              ),
              const SizedBox(height: AppSpacing.lg),
              SecurityBanner(
                tone: SecurityTone.info,
                title: l10n.securityTip,
                message: l10n.securityTipMessage,
                compact: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SecurityTile extends StatelessWidget {
  const _SecurityTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.circular(AppRadius.lg),
        child: ListTile(
          minLeadingWidth: 32,
          leading: Icon(icon, color: AppColors.primaryBlue, size: 22),
          title: Text(
            title,
            style: AppTextStyles.bodyLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: AppTextStyles.labelMedium.copyWith(
              color: AppColors.textMuted,
              fontSize: 11,
            ),
            maxLines: 2,
          ),
          trailing:
              trailing ??
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
          onTap: onTap,
          minTileHeight: SecurityTokens.minTouchTarget,
        ),
      ),
    );
  }
}
