import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/ui/design_system.dart';
import '../controllers/mfa_controller.dart';

class MfaSetupPage extends ConsumerStatefulWidget {
  const MfaSetupPage({super.key});

  @override
  ConsumerState<MfaSetupPage> createState() => _MfaSetupPageState();
}

class _MfaSetupPageState extends ConsumerState<MfaSetupPage> {
  final OtpInputController _code = OtpInputController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(mfaControllerProvider).enrollment == null) {
        ref.read(mfaControllerProvider.notifier).beginEnrollment();
      }
    });
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _confirm(String code) async {
    final ok = await ref
        .read(mfaControllerProvider.notifier)
        .submitCode(code, flow: MfaFlow.enrollment);
    if (!mounted || !ok) return;
    GoRouter.of(context).go('/mfa/recovery');
  }

  Future<void> _copySecret(String secret) async {
    await Clipboard.setData(ClipboardData(text: secret));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).codesCopied),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(mfaControllerProvider);
    final enrollment = state.enrollment;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              children: [
                AuthHeader(
                  title: l10n.enableTwoFactor,
                  subtitle: l10n.scanCodeInstructions,
                ),
                const SizedBox(height: 12),
                SecurityStatusChip(enabled: state.enabled),
                const SizedBox(height: 24),
                if (enrollment == null)
                  AppLoadingView(message: l10n.securityLoading)
                else ...[
                  GlassCard(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Semantics(
                            label: l10n.scanCodeInstructions,
                            child: _QrPattern(secret: enrollment.secret),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            l10n.setupKeyLabel,
                            style: AppTextStyles.labelMedium.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SelectableText(
                            SecurityDigits.grouped(enrollment.secret),
                            textAlign: TextAlign.center,
                            style: AppTextStyles.codeFont.copyWith(
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () => _copySecret(enrollment.secret),
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: Text(l10n.copySetupKey),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.manualEntryHint,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.textMuted,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  GlassCard(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.verificationInstructions,
                            style: AppTextStyles.bodyMedium,
                          ),
                          const SizedBox(height: 16),
                          OtpInput(
                            controller: _code,
                            autofocus: true,
                            errorText: state.errorCode == null
                                ? null
                                : securityErrorMessage(l10n, state.errorCode),
                            onCompleted: _confirm,
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: AuthButton(
                              text: l10n.confirm,
                              isLoading: state.isBusy,
                              onPressed: () => _confirm(_code.value),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (state.errorCode != null && enrollment == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      securityErrorMessage(l10n, state.errorCode),
                      style: AppTextStyles.labelMedium.copyWith(
                        color: SecurityTokens.danger,
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => GoRouter.of(context).go('/security'),
                  child: Text(l10n.cancel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QrPattern extends StatelessWidget {
  const _QrPattern({required this.secret});

  final String secret;

  @override
  Widget build(BuildContext context) {
    final units = secret.isEmpty ? const <int>[65] : secret.codeUnits;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.circular(AppRadius.lg),
      ),
      child: SizedBox(
        width: 108,
        child: Wrap(
          spacing: 2,
          runSpacing: 2,
          children: List<Widget>.generate(81, (index) {
            final filled = ((units[index % units.length] + index * 7) % 3) != 0;
            return Container(
              width: 10,
              height: 10,
              color: filled ? AppColors.background : Colors.transparent,
            );
          }),
        ),
      ),
    );
  }
}
