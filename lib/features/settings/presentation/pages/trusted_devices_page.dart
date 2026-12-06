import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/localized_widgets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/ui/design_system.dart';
import '../../data/security_repository.dart';
import '../../domain/device_session.dart';

class TrustedDevicesPage extends ConsumerStatefulWidget {
  const TrustedDevicesPage({super.key});

  @override
  ConsumerState<TrustedDevicesPage> createState() => _TrustedDevicesPageState();
}

class _TrustedDevicesPageState extends ConsumerState<TrustedDevicesPage> {
  List<DeviceSession> _sessions = const <DeviceSession>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final sessions = await ref
          .read(securityRepositoryProvider)
          .listSessions();
      if (!mounted) return;
      setState(() {
        _sessions = sessions;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = l10n.securityUnavailable;
        _loading = false;
      });
    }
  }

  Future<bool> _confirm(String title) async {
    final l10n = AppLocalizations.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _revoke(DeviceSession session) async {
    if (!await _confirm(AppLocalizations.of(context).revokeDeviceConfirm)) {
      return;
    }
    await ref.read(securityRepositoryProvider).revokeSession(session.id);
    if (!mounted) return;
    await _load();
    if (!mounted) return;
    _snack(AppLocalizations.of(context).deviceRevoked);
  }

  Future<void> _revokeAll() async {
    if (!await _confirm(AppLocalizations.of(context).revokeAllConfirm)) return;
    await ref.read(securityRepositoryProvider).revokeAllOtherSessions();
    if (!mounted) return;
    await _load();
    if (!mounted) return;
    _snack(AppLocalizations.of(context).allDevicesRevoked);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.primaryGreen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: LocalizedText((strings) => strings.trustedDevices),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: SafeArea(
        child: _loading
            ? AppLoadingView(message: l10n.securityLoading)
            : _error != null
            ? AppErrorView(message: _error!, onRetry: _load)
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.trustedDevicesSubtitle,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SecurityPreviewBadge(label: l10n.previewMode),
                    const SizedBox(height: AppSpacing.md),
                    SecurityBanner(
                      tone: SecurityTone.warning,
                      title: l10n.newLoginTitle,
                      message: l10n.newLoginMessage,
                      actionLabel: l10n.reviewSessions,
                      onAction: _load,
                      compact: true,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (_sessions.isEmpty)
                      AppEmptyView(
                        title: l10n.trustedDevices,
                        message: l10n.allDevicesRevoked,
                      )
                    else
                      ..._sessions.map(
                        (session) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: TrustedDeviceTile(
                            session: session,
                            onRevoke: session.current
                                ? null
                                : () => _revoke(session),
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      height: SecurityTokens.minTouchTarget,
                      child: OutlinedButton.icon(
                        onPressed: _revokeAll,
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: Text(l10n.revokeAllDevices),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SecurityTokens.danger,
                          side: const BorderSide(color: SecurityTokens.danger),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadius.circular(AppRadius.lg),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
