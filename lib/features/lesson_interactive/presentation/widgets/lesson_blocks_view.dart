import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/content_block.dart';

/// Renders the versioned lesson [ContentBlock] list. Pure presentation:
/// no code execution happens here.
class LessonBlocksView extends StatelessWidget {
  final List<ContentBlock> blocks;

  const LessonBlocksView({super.key, required this.blocks});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final block in blocks) ...[
          _BlockView(block: block),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _BlockView extends StatelessWidget {
  final ContentBlock block;
  const _BlockView({required this.block});

  @override
  Widget build(BuildContext context) {
    switch (block) {
      case HeadingBlock(:final text, :final level):
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Text(
            text,
            style:
                (level <= 2
                        ? AppTextStyles.titleLarge
                        : AppTextStyles.titleMedium)
                    .copyWith(fontSize: level <= 2 ? 20 : 17),
          ),
        );
      case ParagraphBlock(:final text):
        return Text(
          text,
          style: AppTextStyles.bodyLarge.copyWith(
            color: AppColors.textSecondary,
            height: 1.7,
            fontSize: 16,
          ),
        );
      case ListBlock(:final items, :final ordered):
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 22,
                      child: Text(
                        ordered ? '${i + 1}.' : '•',
                        style: AppTextStyles.bodyLarge.copyWith(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.w800,
                          height: 1.6,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        items[i],
                        style: AppTextStyles.bodyLarge.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.6,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      case CodeBlock(:final code, :final language, :final caption):
        return _CodeBlock(code: code, language: language, caption: caption);
      case CalloutBlock(:final variant, :final title, :final text):
        return _Callout(variant: variant, title: title, text: text);
      case DividerBlock():
        return const Divider(color: AppColors.cardBorder, height: 24);
    }
  }
}

class _CodeBlock extends StatelessWidget {
  final String code;
  final String language;
  final String? caption;

  const _CodeBlock({required this.code, required this.language, this.caption});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF070A0F),
        borderRadius: AppRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.code_rounded,
                  color: AppColors.primaryYellow,
                  size: 16,
                ),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    caption?.isNotEmpty == true ? caption! : language,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: l10n.copyCode,
                  icon: const Icon(
                    Icons.copy_rounded,
                    color: AppColors.textMuted,
                    size: 18,
                  ),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: code));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.codeCopied),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: SelectableText(
              code,
              style: const TextStyle(
                fontFamily: 'FiraCode',
                fontSize: 13.5,
                color: AppColors.textPrimary,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Callout extends StatelessWidget {
  final CalloutVariant variant;
  final String? title;
  final String text;

  const _Callout({required this.variant, this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (variant) {
      CalloutVariant.tip => (
        AppColors.primaryBlue,
        Icons.tips_and_updates_rounded,
      ),
      CalloutVariant.note => (
        AppColors.primaryCyan,
        Icons.info_outline_rounded,
      ),
      CalloutVariant.warning => (
        AppColors.primaryYellow,
        Icons.warning_amber_rounded,
      ),
      CalloutVariant.mistake => (AppColors.pink, Icons.error_outline_rounded),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: AppRadius.circular(AppRadius.lg),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title?.isNotEmpty == true) ...[
                  Text(
                    title!,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  text,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
