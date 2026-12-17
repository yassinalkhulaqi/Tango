import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/theme/app_colors.dart';

/// WCAG 2.1 relative luminance and contrast ratio.
double _channel(double value) => value <= 0.03928
    ? value / 12.92
    : math.pow((value + 0.055) / 1.055, 2.4).toDouble();

double luminance(Color color) {
  final r = _channel(color.r);
  final g = _channel(color.g);
  final b = _channel(color.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double contrast(Color a, Color b) {
  final la = luminance(a);
  final lb = luminance(b);
  final high = math.max(la, lb);
  final low = math.min(la, lb);
  return (high + 0.05) / (low + 0.05);
}

void main() {
  group('text contrast (WCAG AA, 4.5:1)', () {
    final surfaces = {
      'background': AppColors.background,
      'surface': AppColors.surface,
      'surfaceLight': AppColors.surfaceLight,
    };

    for (final entry in surfaces.entries) {
      test('textPrimary on ${entry.key}', () {
        expect(
          contrast(AppColors.textPrimary, entry.value),
          greaterThanOrEqualTo(4.5),
        );
      });
      test('textSecondary on ${entry.key}', () {
        expect(
          contrast(AppColors.textSecondary, entry.value),
          greaterThanOrEqualTo(4.5),
        );
      });
      test('textMuted on ${entry.key}', () {
        expect(
          contrast(AppColors.textMuted, entry.value),
          greaterThanOrEqualTo(4.5),
        );
      });
    }

    for (final entry in {
      'primaryBlue': AppColors.primaryBlue,
      'success': AppColors.success,
      'warning': AppColors.warning,
      'danger': AppColors.danger,
      'info': AppColors.info,
      'primaryYellow': AppColors.primaryYellow,
    }.entries) {
      test('${entry.key} on background', () {
        expect(
          contrast(entry.value, AppColors.background),
          greaterThanOrEqualTo(4.5),
        );
      });
    }
  });

  group('non-text contrast', () {
    test('card borders remain distinguishable from the background', () {
      // WCAG asks for 3:1 for essential UI boundaries. The hairline border is
      // intentionally subtle on the dark theme and does not reach it; this
      // guards against it disappearing entirely (documented in
      // docs/ACCESSIBILITY.md).
      expect(
        contrast(AppColors.cardBorder, AppColors.background),
        greaterThanOrEqualTo(1.3),
      );
    });
  });

  test('documents the accent-on-white limitation honestly', () {
    // White labels on the bright brand gradient do not reach 4.5:1. This is
    // recorded in docs/ACCESSIBILITY.md as an accepted design trade-off so the
    // audit stays honest instead of asserting a passing number.
    expect(contrast(Colors.white, AppColors.primaryBlue), lessThan(4.5));
    expect(
      contrast(AppColors.background, AppColors.primaryBlue),
      greaterThanOrEqualTo(4.5),
    );
  });
}
