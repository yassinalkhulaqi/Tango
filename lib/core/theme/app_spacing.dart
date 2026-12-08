import 'package:flutter/material.dart';

/// 4pt spacing scale shared by every screen.
///
/// Prefer the named steps over raw numbers so layouts stay on the grid.
abstract final class AppSpacing {
  static const double none = 0;
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 40;
  static const double massive = 48;
  static const double giant = 64;
  static const double colossal = 96;

  /// Ordered scale, useful for previews and token tests.
  static const List<double> scale = [
    none,
    xxs,
    xs,
    sm,
    md,
    lg,
    xl,
    xxl,
    xxxl,
    huge,
    massive,
    giant,
    colossal,
  ];

  /// Horizontal page gutter - wide enough for phones, comfortable on desktop.
  static const double pageGutter = xxl;

  /// Inner padding of cards and sheets.
  static const EdgeInsets cardPadding = EdgeInsets.all(xxl);

  /// Horizontal-only page inset.
  static const EdgeInsets pageInsets = EdgeInsets.symmetric(
    horizontal: pageGutter,
  );

  /// Vertical rhythm between major sections.
  static const EdgeInsets sectionGap = EdgeInsets.only(bottom: xxxl);

  // Common EdgeInsets.
  static EdgeInsets all(double size) => EdgeInsets.all(size);
  static EdgeInsets symmetric({double horizontal = 0, double vertical = 0}) =>
      EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
  static EdgeInsets only({
    double left = 0,
    double top = 0,
    double right = 0,
    double bottom = 0,
  }) => EdgeInsets.only(left: left, top: top, right: right, bottom: bottom);

  // Ready-made gaps for Column/Row children.
  static const SizedBox gapXxs = SizedBox(height: xxs, width: xxs);
  static const SizedBox gapXs = SizedBox(height: xs, width: xs);
  static const SizedBox gapSm = SizedBox(height: sm, width: sm);
  static const SizedBox gapMd = SizedBox(height: md, width: md);
  static const SizedBox gapLg = SizedBox(height: lg, width: lg);
  static const SizedBox gapXl = SizedBox(height: xl, width: xl);
  static const SizedBox gapXxl = SizedBox(height: xxl, width: xxl);
  static const SizedBox gapXxxl = SizedBox(height: xxxl, width: xxxl);
  static const SizedBox gapHuge = SizedBox(height: huge, width: huge);

  static const SizedBox verticalXs = SizedBox(height: xs);
  static const SizedBox verticalSm = SizedBox(height: sm);
  static const SizedBox verticalMd = SizedBox(height: md);
  static const SizedBox verticalLg = SizedBox(height: lg);
  static const SizedBox verticalXl = SizedBox(height: xl);
  static const SizedBox verticalXxl = SizedBox(height: xxl);
  static const SizedBox verticalXxxl = SizedBox(height: xxxl);

  static const SizedBox horizontalSm = SizedBox(width: sm);
  static const SizedBox horizontalMd = SizedBox(width: md);
  static const SizedBox horizontalLg = SizedBox(width: lg);
  static const SizedBox horizontalXl = SizedBox(width: xl);

  /// Maps a 0..1 progress value onto the scale (handy for responsive spacing).
  static double lerp(double progress) {
    final max = scale.last;
    return (max * progress.clamp(0.0, 1.0));
  }
}
