import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

/// Canonical glass surface for cards and overlays.
///
/// Pass `enableBlur: false` where backdrop filters are unsupported or too
/// expensive (golden tests, low-end devices, reduced-motion contexts).
class GlassCard extends StatelessWidget {
  final Widget child;
  final double borderWidth;
  final Color borderColor;
  final double blurRadius;
  final double blurSigma;
  final Offset shadowOffset;
  final BorderRadiusGeometry? borderRadius;
  final bool enableBlur;
  final EdgeInsetsGeometry padding;

  const GlassCard({
    super.key,
    required this.child,
    this.borderWidth = 1.0,
    this.borderColor = AppColors.cardBorder,
    this.blurRadius = 16,
    this.blurSigma = 10,
    this.shadowOffset = Offset.zero,
    this.borderRadius,
    this.enableBlur = true,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? AppRadius.card;
    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: blurRadius,
            offset: shadowOffset,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: enableBlur
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                child: _glassSurface(radius),
              )
            : _glassSurface(radius),
      ),
    );
  }

  Widget _glassSurface(BorderRadiusGeometry radius) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.glassBackground,
        borderRadius: radius,
        border: Border.all(
          color: borderColor.withValues(alpha: 0.2),
          width: borderWidth,
        ),
      ),
      child: child,
    );
  }
}

/// Solid, bordered card - the default container for content blocks.
///
/// Unlike [GlassCard] it does not blur the backdrop, so it is cheap enough for
/// long lists and works everywhere.
class SurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;
  final Color? color;
  final Color? borderColor;
  final int elevation;
  final VoidCallback? onTap;

  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.cardPadding,
    this.borderRadius,
    this.color,
    this.borderColor,
    this.elevation = 0,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? AppRadius.card;
    final decoration = BoxDecoration(
      color: color ?? AppColors.surface,
      borderRadius: radius,
      border: Border.all(color: borderColor ?? AppColors.cardBorder),
      boxShadow: AppShadows.elevation(elevation),
    );

    if (onTap == null) {
      return Container(padding: padding, decoration: decoration, child: child);
    }

    return Container(
      decoration: decoration,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          hoverColor: AppColors.alpha(AppColors.textPrimary, 0.04),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Title row for a content section with an optional trailing action.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;
  final EdgeInsetsGeometry padding;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.titleMedium),
                if (subtitle != null) ...[
                  AppSpacing.verticalXs,
                  Text(subtitle!, style: AppTextStyles.bodySmall),
                ],
              ],
            ),
          ),
          if (action != null) ...[AppSpacing.horizontalMd, action!],
        ],
      ),
    );
  }
}
