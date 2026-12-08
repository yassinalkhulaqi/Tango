import 'package:flutter/material.dart';

/// Corner-radius scale. Keep every rounded surface on one of these steps.
abstract final class AppRadius {
  static const double none = 0;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 14;
  static const double xl = 16;
  static const double xxl = 20;
  static const double xxxl = 24;
  static const double xxxl2 = 28;

  /// Fully rounded ends (chips, avatars, pills).
  static const double pill = 999;

  static const List<double> scale = [
    none,
    xs,
    sm,
    md,
    lg,
    xl,
    xxl,
    xxxl,
    xxxl2,
  ];

  static BorderRadius all(double radius) =>
      BorderRadius.all(Radius.circular(radius));
  static BorderRadius circular(double radius) => BorderRadius.circular(radius);

  /// Rounded only at the top - sheets and bottom-anchored panels.
  static BorderRadius top(double radius) => BorderRadius.vertical(
    top: Radius.circular(radius),
  );

  /// Rounded only at the bottom - dropdowns and tooltips.
  static BorderRadius bottom(double radius) => BorderRadius.vertical(
    bottom: Radius.circular(radius),
  );

  // Common presets.
  static const BorderRadius card = BorderRadius.all(Radius.circular(xxl));
  static const BorderRadius sheet = BorderRadius.vertical(
    top: Radius.circular(xxxl),
  );
  static const BorderRadius field = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
  static const BorderRadius chip = BorderRadius.all(Radius.circular(sm));
}
