import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/ui/design_system.dart';
import '../controllers/mfa_controller.dart';

class StepUpPage extends ConsumerStatefulWidget {
  const StepUpPage({super.key, this.returnTo});

  final String? returnTo;

  @override
  ConsumerState<StepUpPage> createState() => _StepUpPageState();
}

class _StepUpPageState extends ConsumerState<StepUpPage> {
  final OtpInputController _code = OtpInputController();
  final TextEditingController _password = TextEditingController();
  StepUpMethod? _method;
  bool _obscure = true;

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _verifyWithCode(String code) async {
    final ok = await ref
        .read(mfaControllerProvider.notifier)
        .submitCode(code, flow: MfaFlow.stepUp);
    if (!mounted || !ok) return;
    _finish();
  }

  Future<void> _verifyWithPassword() async {
    final ok = await ref
        .read(mfaControllerProvider.notifier)
        .stepUpWithPassword(_password.text);
    if (!mounted || !ok) return;
    _finish();
  }

  void _finish() {
    final target = widget.returnTo;
    final safe =
        target != null && target.startsWith('/') && !target.startsWith('//')
        ? target
        : '/security';
    GoRouter.of(context).go(safe);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(mfaControllerProvider);
    final error = state.errorCode == null
        ? null
        : securityErrorMessage(l10n, state.errorCode);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.xl,
            ),
            child: Column(
              children: [
                AuthHeader(
                  title: l10n.stepUpTitle,
                  subtitle: l10n.stepUpMessage,
                ),
                const SizedBox(height: AppSpacing.xl),
                GlassCard(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_method == null) ...[
                          SecurityBanner(
                            tone: SecurityTone.info,
                            title: l10n.stepUpTitle,
                            message: l10n.stepUpMessage,
                            compact: true,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          SizedBox(
                            width: double.infinity,
                            height: SecurityTokens.minTouchTarget,
                            child: FilledButton.icon(
                              onPressed: () => setState(
                                () => _method = StepUpMethod.appCode,
                              ),
                              icon: const Icon(Icons.apps_rounded, size: 18),
                              label: Text(l10n.stepUpWithCode),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          SizedBox(
                            width: double.infinity,
                            height: SecurityTokens.minTouchTarget,
                            child: OutlinedButton.icon(
                              onPressed: () => setState(
                                () => _method = StepUpMethod.password,
                              ),
                              icon: const Icon(
                                Icons.lock_outline_rounded,
                                size: 18,
                              ),
                              label: Text(l10n.stepUpWithPassword),
                            ),
                          ),
                        ] else if (_method == StepUpMethod.appCode) ...[
                          Text(
                            l10n.verificationInstructions,
                            style: AppTextStyles.bodyMedium,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          OtpInput(
                            controller: _code,
                            autofocus: true,
                            errorText: error,
                            onCompleted: _verifyWithCode,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          SizedBox(
                            width: double.infinity,
                            child: AuthButton(
                              text: l10n.confirm,
                              isLoading: state.isBusy,
                              onPressed: () => _verifyWithCode(_code.value),
                            ),
                          ),
                        ] else ...[
                          PasswordField(
                            controller: _password,
                            label: l10n.password,
                            obscureText: _obscure,
                            onToggle: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                          if (error != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                error,
                                style: AppTextStyles.labelMedium.copyWith(
                                  color: SecurityTokens.danger,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          SizedBox(
                            width: double.infinity,
                            child: AuthButton(
                              text: l10n.confirm,
                              isLoading: state.isBusy,
                              onPressed: _verifyWithPassword,
                            ),
                          ),
                        ],
                        if (_method != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          TextButton(
                            onPressed: () => setState(() => _method = null),
                            child: Text(l10n.back),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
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
