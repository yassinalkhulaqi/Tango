import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/ui/design_system.dart';
import '../../../ui_components/widgets/security_banner.dart';
import '../controllers/email_verification_controller.dart';

class VerifyEmailPage extends ConsumerStatefulWidget {
  const VerifyEmailPage({super.key});

  @override
  ConsumerState<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends ConsumerState<VerifyEmailPage> {
  final TextEditingController _code = TextEditingController();
  bool _requested = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final controller = ref.read(emailVerificationControllerProvider.notifier);
      await controller.load();
      if (!mounted) return;
      final state = ref.read(emailVerificationControllerProvider);
      if (state.needsVerification && !_requested) {
        _requested = true;
        final sent = await controller.request();
        if (sent && mounted) {
          final token = ref.read(emailVerificationControllerProvider).devToken;
          if (token != null) _code.text = token;
          _showSnack(AppLocalizations.of(context).verifyEmailSentMessage);
        }
      }
    });
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.primaryBlue),
    );
  }

  Future<void> _resend() async {
    final sent = await ref
        .read(emailVerificationControllerProvider.notifier)
        .request();
    if (!mounted) return;
    final state = ref.read(emailVerificationControllerProvider);
    if (sent) {
      final token = state.devToken;
      if (token != null) _code.text = token;
      _showSnack(AppLocalizations.of(context).verifyEmailSentMessage);
    } else if (state.errorCode != null) {
      _showSnack(_errorMessage(state.errorCode!));
    }
  }

  Future<void> _submit() async {
    final ok = await ref
        .read(emailVerificationControllerProvider.notifier)
        .verify(_code.text);
    if (!mounted) return;
    final state = ref.read(emailVerificationControllerProvider);
    if (ok) {
      _showSnack(AppLocalizations.of(context).emailVerifiedMessage);
    } else if (state.errorCode != null) {
      _showSnack(_errorMessage(state.errorCode!));
    }
  }

  String _errorMessage(String code) {
    final l10n = AppLocalizations.of(context);
    return switch (code) {
      'invalid_verification_token' => l10n.invalidVerificationCode,
      'invalid_format' => l10n.invalidVerificationCode,
      _ => l10n.errorMessage,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(emailVerificationControllerProvider);
    final verified = state.verified == true;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(l10n.verifyEmailTitle),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (verified)
                SecurityBanner(
                  tone: SecurityTone.success,
                  title: l10n.emailVerifiedMessage,
                  message: state.email ?? '',
                )
              else ...[
                SecurityBanner(
                  tone: SecurityTone.info,
                  title: l10n.verifyEmailTitle,
                  message: l10n.verifyEmailDescription,
                ),
                const SizedBox(height: AppSpacing.xl),
                TextField(
                  controller: _code,
                  keyboardType: TextInputType.text,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: l10n.verifyEmailCodeLabel,
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: AppRadius.circular(AppRadius.lg),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: state.isBusy ? null : _submit,
                    child: state.phase == EmailVerificationPhase.verifying
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.verifyEmailSubmit),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Center(
                  child: TextButton(
                    onPressed: state.isBusy ? null : _resend,
                    child: Text(l10n.verifyEmailResend),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
