import 'package:flutter/material.dart';

/// Motion language: short, purposeful, never blocking.
///
/// Durations follow a t-shirt scale; curves are shared so every transition
/// feels like part of the same product. Respect the user's reduced-motion
/// preference at the call site (see `AppMotionPreferences`).
abstract final class AppMotion {
  // Durations.
  static const Duration instant = Duration(milliseconds: 80);
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration snappy = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration smooth = Duration(milliseconds: 350);
  static const Duration slow = Duration(milliseconds: 500);
  static const Duration hero = Duration(milliseconds: 600);
  static const Duration indicator = Duration(milliseconds: 300);
  static const Duration feedback = Duration(milliseconds: 200);
  static const Duration tap = Duration(milliseconds: 150);
  static const Duration skeletonSweep = Duration(milliseconds: 1400);
  static const Duration brandReveal = Duration(milliseconds: 1600);
  static const Duration splashHold = Duration(milliseconds: 900);
  static const Duration shimmer = Duration(milliseconds: 1500);
  static const Duration celebration = Duration(milliseconds: 800);
  static const Duration levelUp = Duration(milliseconds: 1200);
  static const Duration pageTransition = Duration(milliseconds: 350);

  /// Micro-interactions.
  static const Duration hover = fast;
  static const Duration press = snappy;
  static const Duration focus = fast;

  /// Entrances / exits.
  static const Duration enter = normal;
  static const Duration exit = snappy;

  /// Stagger step between list items.
  static const Duration staggerStep = Duration(milliseconds: 80);

  // Curves.
  static const Curve easeIn = Curves.easeIn;
  static const Curve easeOut = Curves.easeOut;
  static const Curve easeInOut = Curves.easeInOut;
  static const Curve easeOutBack = Curves.easeOutBack;
  static const Curve easeOutCubic = Curves.easeOutCubic;
  static const Curve bounce = Curves.bounceOut;
  static const Curve elastic = Curves.elasticOut;

  /// Material 3 style standard curves.
  static const Curve standard = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve emphasizedDecelerate = Cubic(0.05, 0.7, 0.1, 1.0);
  static const Curve emphasizedAccelerate = Cubic(0.3, 0.0, 0.8, 0.15);
  static const Curve linear = Curves.linear;

  static const double maxAnimationTime = 800.0;

  /// Delay for the item at [index] in a staggered list.
  static Duration stagger(int index) =>
      staggerStep * index.clamp(0, maxAnimationTime ~/ 80);

  /// Collapses a duration to zero when reduced motion is requested.
  static Duration resolve(bool reduced, Duration duration) =>
      reduced ? Duration.zero : duration;

  /// Collapses a curve to linear when reduced motion is requested.
  static Curve resolveCurve(bool reduced, Curve curve) =>
      reduced ? Curves.linear : curve;
}

/// Named bezier curves for expressive motion.
abstract final class AppEasing {
  static const Cubic confident = Cubic(0.4, 0.0, 0.2, 1.0);
  static const Cubic playful = Cubic(0.68, -0.55, 0.265, 1.55);
  static const Cubic smooth = Cubic(0.23, 1, 0.32, 1);
  static const Cubic spring = Cubic(0.34, 1.56, 0.64, 1);
}
