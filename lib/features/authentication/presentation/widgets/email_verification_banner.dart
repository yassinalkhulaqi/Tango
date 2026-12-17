import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../ui_components/widgets/security_banner.dart';
import '../controllers/email_verification_controller.dart';

/// Compact prompt shown on the dashboard until the address is confirmed.
/// It disappears as soon as the account is verified.
class EmailVerificationBanner extends ConsumerStatefulWidget {
  const EmailVerificationBanner({super.key});

  @override
  ConsumerState<EmailVerificationBanner> createState() =>
      _EmailVerificationBannerState();
}

class _EmailVerificationBannerState
    extends ConsumerState<EmailVerificationBanner> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(emailVerificationControllerProvider.notifier).load();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(emailVerificationControllerProvider);
    if (!state.needsVerification) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SecurityBanner(
        tone: SecurityTone.warning,
        title: l10n.verifyEmailTitle,
        message: l10n.verifyEmailBanner,
        actionLabel: l10n.verifyEmailSubmit,
        onAction: () => context.go('/verify-email'),
        compact: true,
      ),
    );
  }
}
