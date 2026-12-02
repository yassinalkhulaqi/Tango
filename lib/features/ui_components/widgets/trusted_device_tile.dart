import 'package:flutter/material.dart';

import '../../../core/a11y/accessible_widgets.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/ui/security_tokens.dart';
import '../../settings/domain/device_session.dart';
import 'ui_component_library.dart';

extension DeviceSessionIcon on DeviceSession {
  IconData get icon => switch (kind) {
    DeviceKind.phone => Icons.smartphone_rounded,
    DeviceKind.tablet => Icons.tablet_rounded,
    DeviceKind.laptop => Icons.laptop_rounded,
    DeviceKind.desktop => Icons.desktop_windows_rounded,
    DeviceKind.browser => Icons.language_rounded,
  };
}

class TrustedDeviceTile extends StatelessWidget {
  const TrustedDeviceTile({
    super.key,
    required this.session,
    this.onRevoke,
    this.confirming = false,
  });

  final DeviceSession session;
  final VoidCallback? onRevoke;
  final bool confirming;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final subtitle = session.location == null
        ? session.lastActive
        : '${session.lastActive} · ${session.location}';
    return GlassCard(
      borderRadius: AppRadius.circular(AppRadius.lg),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color:
                    (session.current
                            ? SecurityTokens.info
                            : AppColors.primaryBlue)
                        .withValues(alpha: 0.12),
                borderRadius: AppRadius.circular(AppRadius.md),
              ),
              child: Icon(
                session.icon,
                color: session.current
                    ? SecurityTokens.info
                    : AppColors.textSecondary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          session.name,
                          style: AppTextStyles.bodyLarge.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (session.current) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: SecurityTokens.success.withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: AppRadius.circular(AppRadius.xxl),
                          ),
                          child: Text(
                            l10n.currentDevice,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: SecurityTokens.success,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Semantics(
                    label: '${l10n.lastActive}: $subtitle',
                    child: Text(
                      subtitle,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            if (!session.current && onRevoke != null)
              AccessibleIconButton(
                icon: confirming
                    ? Icons.check_circle_outline_rounded
                    : Icons.delete_outline_rounded,
                label: l10n.revokeDevice,
                color: SecurityTokens.danger,
                onPressed: onRevoke!,
              ),
          ],
        ),
      ),
    );
  }
}
