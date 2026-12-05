import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';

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
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? AppRadius.circular(AppRadius.xl);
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
