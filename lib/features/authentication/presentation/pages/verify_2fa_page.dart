import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/forms/app_validators.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/ui/design_system.dart';
import '../controllers/mfa_controller.dart';

class Verify2faPage extends ConsumerStatefulWidget {
  const Verify2faPage({
    super.key,
    this.flow = MfaFlow.challenge,
    this.returnTo,
  });

  final MfaFlow flow;
  final String? returnTo;

  @override
  ConsumerState<Verify2faPage> createState() => _Verify2faPageState();
}

class _Verify2faPageState extends ConsumerState<Verify2faPage> {
  final OtpInputController _code = OtpInputController();
  final TextEditingController _recovery = TextEditingController();
  bool _usingRecovery = false;

  @override
  void initState() {
    super.initState();
    ref.read(mfaControllerProvider.notifier).resetAttempts();
  }

  @override
  void dispose() {
    _code.dispose();
    _recovery.dispose();
    super.dispose();
  }

  Future<void> _submit(String code) async {
    final controller = ref.read(mfaControllerProvider.notifier);
    final verified = _usingRecovery
        ? await controller.submitRecoveryCode(code)
        : await controller.submitCode(code, flow: widget.flow);
    if (!mounted || !verified) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).verificationSuccess),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
    GoRouter.of(context).go(_safeTarget());
  }

  String _safeTarget() {
    final target = widget.returnTo;
    if (target == null || !target.startsWith('/') || target.startsWith('//')) {
      return '/home';
    }
    return target;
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
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              children: [
                AuthHeader(
                  title: l10n.verificationCode,
                  subtitle: l10n.verificationInstructions,
                ),
                const SizedBox(height: 12),
                SecurityPreviewBadge(label: l10n.previewMode),
                const SizedBox(height: 24),
                GlassCard(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        if (!_usingRecovery)
                          OtpInput(
                            controller: _code,
                            errorText: error,
                            autofocus: true,
                            onChanged: (_) {
                              if (state.errorCode != null) {
                                ref
                                    .read(mfaControllerProvider.notifier)
                                    .reset();
                              }
                            },
                            onCompleted: _submit,
                          )
                        else ...[
                          AuthTextField(
                            controller: _recovery,
                            label: l10n.recoveryCodeHint,
                            hint: 'XXXX-XXXX-XXXX',
                            prefixIcon: Icons.key_rounded,
                            validator: AppValidators.required(
                              l10n,
                              message: l10n.enterSixDigits,
                            ),
                          ),
                          if (error != null) ...[
                            const SizedBox(height: 10),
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
                        ],
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: AuthButton(
                            text: l10n.confirm,
                            isLoading: state.isBusy,
                            onPressed: () => _submit(
                              _usingRecovery ? _recovery.text : _code.value,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextButton(
                          onPressed: () =>
                              setState(() => _usingRecovery = !_usingRecovery),
                          child: Text(
                            _usingRecovery
                                ? l10n.enterCode
                                : l10n.useRecoveryCode,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SecurityBanner(
                  tone: SecurityTone.info,
                  title: l10n.securityTip,
                  message: l10n.securityTipMessage,
                  compact: true,
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    } else {
                      GoRouter.of(context).go('/home');
                    }
                  },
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
