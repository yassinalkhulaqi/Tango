import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/ui/security_tokens.dart';

enum SecurityTone { info, success, warning, danger }

class SecurityBanner extends StatelessWidget {
  const SecurityBanner({
    super.key,
    required this.title,
    required this.message,
    this.tone = SecurityTone.info,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final String title;
  final String message;
  final SecurityTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final accent = _accent(tone);
    final icon = _icon(tone);
    return Semantics(
      container: true,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(compact ? 12 : 16),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.09),
          borderRadius: AppRadius.circular(AppRadius.lg),
          border: Border.all(color: accent.withValues(alpha: 0.35)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: accent, size: compact ? 18 : 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.titleSmall.copyWith(
                      color: accent,
                      fontSize: compact ? 13 : 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: compact ? 12 : 13,
                    ),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: 10),
                    Semantics(
                      button: true,
                      child: GestureDetector(
                        onTap: onAction,
                        child: Text(
                          actionLabel!,
                          style: AppTextStyles.labelMedium.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _accent(SecurityTone tone) => switch (tone) {
    SecurityTone.success => SecurityTokens.success,
    SecurityTone.warning => SecurityTokens.warning,
    SecurityTone.danger => SecurityTokens.danger,
    SecurityTone.info => SecurityTokens.info,
  };

  IconData _icon(SecurityTone tone) => switch (tone) {
    SecurityTone.success => Icons.verified_rounded,
    SecurityTone.warning => Icons.warning_amber_rounded,
    SecurityTone.danger => Icons.error_outline_rounded,
    SecurityTone.info => Icons.info_outline_rounded,
  };
}

class SecurityPreviewBadge extends StatelessWidget {
  const SecurityPreviewBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: SecurityTokens.info.withValues(alpha: 0.1),
        borderRadius: AppRadius.circular(AppRadius.xxl),
        border: Border.all(color: SecurityTokens.info.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(color: SecurityTokens.info),
      ),
    );
  }
}

class SecurityStatusChip extends StatelessWidget {
  const SecurityStatusChip({super.key, required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = enabled ? SecurityTokens.success : AppColors.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.circular(AppRadius.xxl),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        enabled ? l10n.twoFactorEnabled : l10n.twoFactorDisabled,
        style: AppTextStyles.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
