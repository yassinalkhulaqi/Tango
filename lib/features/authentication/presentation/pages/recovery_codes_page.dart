import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/design_system.dart';
import '../controllers/mfa_controller.dart';

class RecoveryCodesPage extends ConsumerWidget {
  const RecoveryCodesPage({super.key});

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
                    onRegenerate: () => ref
                        .read(mfaControllerProvider.notifier)
                        .regenerateCodes(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
