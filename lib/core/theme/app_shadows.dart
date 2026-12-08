import 'package:flutter/material.dart';

/// Elevation is expressed as a small set of layered shadows.
///
/// Use [elevation] with a Material-style level (0-5) instead of hand-rolling
/// shadows per widget; the levels stay consistent as the palette evolves.
abstract final class AppShadows {
  static const List<BoxShadow> none = [];

  static const BoxShadow soft = BoxShadow(
    color: Color(0x1A000000),
    blurRadius: 8,
    offset: Offset(0, 2),
  );

  static const BoxShadow medium = BoxShadow(
    color: Color(0x26000000),
    blurRadius: 16,
    offset: Offset(0, 4),
  );

  static const BoxShadow strong = BoxShadow(
    color: Color(0x33000000),
    blurRadius: 24,
    offset: Offset(0, 8),
  );

  static const BoxShadow floating = BoxShadow(
    color: Color(0x40000000),
    blurRadius: 40,
    offset: Offset(0, 16),
  );

  /// Material elevation levels 0..5.
  static const Map<int, List<BoxShadow>> _levels = {
    0: none,
    1: [soft],
    2: [medium],
    3: [medium, soft],
    4: [strong, soft],
    5: [floating, medium],
  };

  /// Shadow list for an elevation level, clamped to the supported range.
  static List<BoxShadow> elevation(int level) =>
      _levels[level.clamp(0, 5)] ?? none;

  /// Colored glow used for primary actions, streaks and focus rings.
  static BoxShadow glow(
    Color color, {
    double blurRadius = 20,
    double spreadRadius = 2,
  }) {
    return BoxShadow(
      color: color.withValues(alpha: 0.35),
      blurRadius: blurRadius,
      spreadRadius: spreadRadius,
      offset: Offset.zero,
    );
  }

  /// Focus ring drawn around interactive elements when keyboard-focused.
  static BoxShadow focusRing(Color color) => BoxShadow(
    color: color.withValues(alpha: 0.45),
    blurRadius: 0,
    spreadRadius: 2,
  );
}
