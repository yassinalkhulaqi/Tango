import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/design_system.dart';
import '../controllers/mfa_controller.dart';

class RecoveryCodesPage extends ConsumerWidget {
  const RecoveryCodesPage({super.key});

  Future<String?> _promptCode(BuildContext context) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(dialogContext).verificationCode),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(counterText: ''),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppLocalizations.of(dialogContext).cancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(AppLocalizations.of(dialogContext).confirm),
          ),
        ],
      ),
    );
  }

  Future<void> _regenerate(BuildContext context, WidgetRef ref) async {
    final code = await _promptCode(context);
    if (code == null || code.isEmpty) return;
    await ref.read(mfaControllerProvider.notifier).regenerateCodes(code);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(mfaControllerProvider);
    final codes = state.enrollment?.recoveryCodes ?? const <String>[];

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
                  title: l10n.recoveryCodesTitle,
                  subtitle: l10n.recoveryCodesInstructions,
                ),
                const SizedBox(height: 24),
                if (codes.isEmpty)
                  AppEmptyView(
                    title: l10n.recoveryCodesTitle,
                    message: l10n.securityUnavailable,
                    actionLabel: l10n.back,
                    onAction: () => GoRouter.of(context).go('/security'),
                  )
                else
                  RecoveryCodeCard(
                    codes: codes,
                    onSaved: () => GoRouter.of(context).go('/security'),
                    onRegenerate: () => _regenerate(context, ref),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
