import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/ui/security_tokens.dart';
import 'premium_button.dart';
import 'security_banner.dart';
import 'ui_component_library.dart';

typedef RecoveryCodeCopier = Future<void> Function(String text);

class RecoveryCodeCard extends StatefulWidget {
  const RecoveryCodeCard({
    super.key,
    required this.codes,
    this.onSaved,
    this.onRegenerate,
    this.copier = _clipboardCopier,
    this.confirmed = false,
  });

  final List<String> codes;
  final VoidCallback? onSaved;
  final VoidCallback? onRegenerate;
  final RecoveryCodeCopier copier;
  final bool confirmed;

  static Future<void> _clipboardCopier(String text) =>
      Clipboard.setData(ClipboardData(text: text));

  @override
  State<RecoveryCodeCard> createState() => _RecoveryCodeCardState();
}

class _RecoveryCodeCardState extends State<RecoveryCodeCard> {
  bool _revealed = false;
  bool _copied = false;
  bool _saving = false;

  Future<void> _copy() async {
    await widget.copier(widget.codes.join('\n'));
    if (!mounted) return;
    setState(() => _copied = true);
  }

  void _save() {
    if (!_revealed || widget.confirmed) return;
    setState(() => _saving = true);
    widget.onSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: SecurityTokens.warning.withValues(alpha: 0.15),
                    borderRadius: AppRadius.circular(AppRadius.md),
                  ),
                  child: const Icon(
                    Icons.key_rounded,
                    color: SecurityTokens.warning,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.recoveryCodesTitle,
                    style: AppTextStyles.titleMedium.copyWith(fontSize: 17),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              l10n.recoveryCodesInstructions,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            SecurityBanner(
              tone: SecurityTone.warning,
              title: l10n.recoveryCodesWarning,
              message: l10n.securityTipMessage,
              compact: true,
            ),
            const SizedBox(height: 18),
            _CodeGrid(codes: widget.codes, revealed: _revealed),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() => _revealed = !_revealed),
                    icon: Icon(
                      _revealed
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      size: 18,
                    ),
                    label: Text(
                      _revealed
                          ? l10n.hideRecoveryCodes
                          : l10n.showRecoveryCodes,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryBlue,
                      side: const BorderSide(color: AppColors.cardBorder),
                      minimumSize: const Size.fromHeight(
                        SecurityTokens.minTouchTarget,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.circular(AppRadius.lg),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _copy,
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: Text(
                      _copied ? l10n.codesCopied : l10n.copyRecoveryCodes,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.cardBorder),
                      minimumSize: const Size.fromHeight(
                        SecurityTokens.minTouchTarget,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.circular(AppRadius.lg),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: PremiumButton(
                text: l10n.recoveryCodesSaved,
                isDisabled: !_revealed || widget.confirmed || _saving,
                onPressed: _save,
              ),
            ),
            if (widget.onRegenerate != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: TextButton(
                  onPressed: widget.onRegenerate,
                  child: Text(
                    l10n.recoveryCodesRegenerate,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CodeGrid extends StatelessWidget {
  const _CodeGrid({required this.codes, required this.revealed});

  final List<String> codes;
  final bool revealed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).recoveryCodesTitle,
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: List<Widget>.generate(codes.length, (index) {
          final text = revealed
              ? SecurityDigits.grouped(codes[index])
              : '•••-•••';
          return Container(
            width: SecurityTokens.codeTileWidth,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(
              color: revealed
                  ? AppColors.surfaceLight
                  : AppColors.surfaceLight.withValues(alpha: 0.45),
              borderRadius: AppRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: AppTextStyles.codeFont.copyWith(
                fontSize: 13,
                color: revealed ? AppColors.primaryYellow : AppColors.textMuted,
              ),
            ),
          );
        }),
      ),
    );
  }
}
