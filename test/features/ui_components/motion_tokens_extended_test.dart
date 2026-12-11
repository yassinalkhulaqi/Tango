import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/theme/app_motion.dart';

void main() {
  group('AppMotion tokens', () {
    test('extended tokens keep their intended magnitudes', () {
      expect(AppMotion.hero, const Duration(milliseconds: 600));
      expect(AppMotion.indicator, const Duration(milliseconds: 300));
      expect(AppMotion.feedback, const Duration(milliseconds: 200));
      expect(AppMotion.tap, const Duration(milliseconds: 150));
      expect(AppMotion.skeletonSweep, const Duration(milliseconds: 1400));
      expect(AppMotion.brandReveal, const Duration(milliseconds: 1600));
      expect(AppMotion.splashHold, const Duration(milliseconds: 900));
      expect(AppMotion.shimmer, const Duration(milliseconds: 1500));
    });

    test('t-shirt scale is strictly ordered', () {
      expect(AppMotion.instant, lessThan(AppMotion.fast));
      expect(AppMotion.fast, lessThan(AppMotion.snappy));
      expect(AppMotion.snappy, lessThan(AppMotion.normal));
      expect(AppMotion.normal, lessThan(AppMotion.smooth));
      expect(AppMotion.smooth, lessThan(AppMotion.slow));
      expect(AppMotion.slow, lessThan(AppMotion.hero));
      expect(AppMotion.hero, lessThan(AppMotion.celebration));
      expect(AppMotion.celebration, lessThan(AppMotion.levelUp));
    });

    test('resolve collapses duration and curve for reduced motion', () {
      expect(AppMotion.resolve(true, AppMotion.slow), Duration.zero);
      expect(AppMotion.resolve(false, AppMotion.slow), AppMotion.slow);
      expect(
        AppMotion.resolveCurve(true, AppMotion.easeOutBack),
        Curves.linear,
      );
      expect(
        AppMotion.resolveCurve(false, AppMotion.easeOutBack),
        AppMotion.easeOutBack,
      );
    });
  });
}
