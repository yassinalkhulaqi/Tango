import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/ui/security_tokens.dart';

enum StepUpMethod { appCode, password }

class StepUpDialog extends StatelessWidget {
  const StepUpDialog({
    super.key,
    required this.title,
    required this.message,
    required this.onMethodSelected,
    this.onCancel,
  });

  final String title;
  final String message;
  final ValueChanged<StepUpMethod> onMethodSelected;
  final VoidCallback? onCancel;

  static Future<StepUpMethod?> show({
    required BuildContext context,
    String? title,
    String? message,
  }) {
    final l10n = AppLocalizations.of(context);
    return showDialog<StepUpMethod>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => StepUpDialog(
        title: title ?? l10n.stepUpTitle,
        message: message ?? l10n.stepUpMessage,
        onMethodSelected: (method) => Navigator.of(dialogContext).pop(method),
        onCancel: () => Navigator.of(dialogContext).pop(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.xl),
        side: BorderSide(color: AppColors.cardBorder),
      ),
      icon: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: SecurityTokens.info.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.shield_rounded,
          color: SecurityTokens.info,
          size: 26,
        ),
      ),
      title: Text(
        title,
        style: AppTextStyles.titleMedium,
        textAlign: TextAlign.center,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: SecurityTokens.minTouchTarget,
            child: FilledButton.icon(
              onPressed: () => onMethodSelected(StepUpMethod.appCode),
              icon: const Icon(Icons.apps_rounded, size: 18),
              label: Text(l10n.stepUpWithCode),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: AppColors.background,
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.circular(AppRadius.lg),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: SecurityTokens.minTouchTarget,
            child: OutlinedButton.icon(
              onPressed: () => onMethodSelected(StepUpMethod.password),
              icon: const Icon(Icons.lock_outline_rounded, size: 18),
              label: Text(l10n.stepUpWithPassword),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.cardBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.circular(AppRadius.lg),
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: onCancel ?? () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}
