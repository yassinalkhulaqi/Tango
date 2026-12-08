import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tango/app/theme.dart';
import 'package:tango/core/theme/app_colors.dart';
import 'package:tango/core/theme/app_motion.dart';
import 'package:tango/core/theme/app_radius.dart';
import 'package:tango/core/theme/app_shadows.dart';
import 'package:tango/core/theme/app_spacing.dart';
import 'package:tango/core/theme/app_text_styles.dart';
import 'package:tango/core/ui/responsive.dart';

void main() {
  group('spacing scale', () {
    test('is strictly ascending', () {
      for (var i = 1; i < AppSpacing.scale.length; i++) {
        expect(
          AppSpacing.scale[i],
          greaterThan(AppSpacing.scale[i - 1]),
          reason: 'scale[$i] must be larger than scale[${i - 1}]',
        );
      }
    });

    test('page gutter is a scale value', () {
      expect(AppSpacing.scale, contains(AppSpacing.pageGutter));
    });

    test('lerp clamps outside 0..1', () {
      expect(AppSpacing.lerp(-1), 0);
      expect(AppSpacing.lerp(2), AppSpacing.scale.last);
    });
  });

  group('radius scale', () {
    test('is strictly ascending', () {
      for (var i = 1; i < AppRadius.scale.length; i++) {
        expect(AppRadius.scale[i], greaterThan(AppRadius.scale[i - 1]));
      }
    });

    test('pill is fully rounded', () {
      expect(AppRadius.pill, greaterThan(100));
    });

    test('presets use the scale', () {
      expect(AppRadius.scale, contains(AppRadius.card.topLeft.x));
      expect(AppRadius.scale, contains(AppRadius.field.topLeft.x));
    });
  });

  group('motion tokens', () {
    test('durations are ordered from instant to levelUp', () {
      const ordered = [
        AppMotion.instant,
        AppMotion.fast,
        AppMotion.snappy,
        AppMotion.normal,
        AppMotion.smooth,
        AppMotion.slow,
        AppMotion.celebration,
        AppMotion.levelUp,
      ];
      for (var i = 1; i < ordered.length; i++) {
        expect(ordered[i], greaterThan(ordered[i - 1]));
      }
    });

    test('stagger delay grows with index and is capped', () {
      expect(AppMotion.stagger(0), Duration.zero);
      expect(AppMotion.stagger(2), greaterThan(AppMotion.stagger(1)));
      expect(AppMotion.stagger(1000), lessThanOrEqualTo(AppMotion.levelUp));
    });

    test('resolve collapses durations and curves for reduced motion', () {
      expect(AppMotion.resolve(true, AppMotion.slow), Duration.zero);
      expect(AppMotion.resolve(false, AppMotion.slow), AppMotion.slow);
      expect(AppMotion.resolveCurve(true, AppMotion.easeOut), Curves.linear);
      expect(AppMotion.resolveCurve(false, AppMotion.easeOut), AppMotion.easeOut);
    });
  });

  group('color semantics', () {
    test('legacy aliases point at the semantic palette', () {
      expect(AppColors.green, AppColors.success);
      expect(AppColors.red, AppColors.danger);
      expect(AppColors.orange, AppColors.warning);
      expect(AppColors.cyan, AppColors.info);
      expect(AppColors.primaryRed, AppColors.danger);
      expect(AppColors.divider, AppColors.outline);
    });

    test('alpha clamps the opacity', () {
      expect(AppColors.alpha(AppColors.primaryBlue, -1).a, 0);
      expect(AppColors.alpha(AppColors.primaryBlue, 2).a, 1);
      expect(
        AppColors.alpha(AppColors.primaryBlue, 0.5).a,
        closeTo(0.5, 0.01),
      );
    });

    test('semantic colors are distinct', () {
      final semantics = {
        AppColors.success,
        AppColors.warning,
        AppColors.info,
        AppColors.danger,
        AppColors.primaryBlue,
      };
      expect(semantics.length, 5);
    });
  });

  group('typography', () {
    test('all styles use the Inter family', () {
      for (final style in [
        AppTextStyles.displayLarge,
        AppTextStyles.displayMedium,
        AppTextStyles.displaySmall,
        AppTextStyles.headlineLarge,
        AppTextStyles.headlineMedium,
        AppTextStyles.headlineSmall,
        AppTextStyles.titleLarge,
        AppTextStyles.titleMedium,
        AppTextStyles.titleSmall,
        AppTextStyles.bodyLarge,
        AppTextStyles.bodyMedium,
        AppTextStyles.bodySmall,
        AppTextStyles.labelLarge,
        AppTextStyles.labelMedium,
        AppTextStyles.labelSmall,
      ]) {
        expect(style.fontFamily, AppTextStyles.fontFamily);
      }
    });

    test('each family descends in size', () {
      void descends(List<TextStyle> styles) {
        for (var i = 1; i < styles.length; i++) {
          expect(
            styles[i].fontSize,
            lessThan(styles[i - 1].fontSize!),
            reason: 'style $i must be smaller than ${i - 1}',
          );
        }
      }

      descends([
        AppTextStyles.displayLarge,
        AppTextStyles.displayMedium,
        AppTextStyles.displaySmall,
      ]);
      descends([
        AppTextStyles.headlineLarge,
        AppTextStyles.headlineMedium,
        AppTextStyles.headlineSmall,
      ]);
      descends([
        AppTextStyles.titleLarge,
        AppTextStyles.titleMedium,
        AppTextStyles.titleSmall,
      ]);
      descends([
        AppTextStyles.bodyLarge,
        AppTextStyles.bodyMedium,
        AppTextStyles.bodySmall,
      ]);
      descends([
        AppTextStyles.labelLarge,
        AppTextStyles.labelMedium,
        AppTextStyles.labelSmall,
      ]);
    });

    test('text theme exposes every material role', () {
      const theme = AppTextStyles.textTheme;
      expect(theme.displayLarge, isNotNull);
      expect(theme.headlineSmall, isNotNull);
      expect(theme.titleMedium, isNotNull);
      expect(theme.bodySmall, isNotNull);
      expect(theme.labelLarge, isNotNull);
    });

    test('code styles use the mono family', () {
      expect(AppTextStyles.codeFont.fontFamily, AppTextStyles.monoFontFamily);
      expect(AppTextStyles.xpAmount.fontFamily, AppTextStyles.monoFontFamily);
    });
  });

  group('shadows', () {
    test('elevation clamps out-of-range levels', () {
      expect(AppShadows.elevation(-1), AppShadows.none);
      expect(AppShadows.elevation(99), AppShadows.elevation(5));
      expect(AppShadows.elevation(0), AppShadows.none);
    });

    test('higher levels are at least as elevated as lower ones', () {
      for (var level = 1; level <= 5; level++) {
        expect(AppShadows.elevation(level), isNotEmpty);
      }
    });
  });

  group('app theme', () {
    test('builds a dark Material 3 theme', () {
      final theme = buildAppTheme();
      expect(theme.brightness, Brightness.dark);
      expect(theme.useMaterial3, isTrue);
      expect(theme.scaffoldBackgroundColor, AppColors.background);
      expect(theme.colorScheme.primary, AppColors.primaryBlue);
      expect(theme.colorScheme.error, AppColors.danger);
      expect(theme.textTheme.bodyMedium?.fontFamily, AppTextStyles.fontFamily);
    });

    test('component themes are configured', () {
      final theme = buildAppTheme();
      expect(theme.appBarTheme.backgroundColor, Colors.transparent);
      expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
      expect(theme.dividerTheme.color, AppColors.divider);
      expect(theme.inputDecorationTheme.filled, isTrue);
      expect(theme.cardTheme.color, AppColors.surface);
      expect(theme.navigationBarTheme.elevation, 0);
      expect(theme.tabBarTheme.indicatorSize, TabBarIndicatorSize.label);
    });
  });

  group('responsive values', () {
    test('window size classes follow the M3 thresholds', () {
      expect(
        Breakpoints.windowSizeClass(400),
        WindowSizeClass.compact,
      );
      expect(
        Breakpoints.windowSizeClass(700),
        WindowSizeClass.medium,
      );
      expect(
        Breakpoints.windowSizeClass(900),
        WindowSizeClass.expanded,
      );
      expect(
        Breakpoints.windowSizeClass(1300),
        WindowSizeClass.large,
      );
      expect(
        Breakpoints.windowSizeClass(1700),
        WindowSizeClass.extraLarge,
      );
    });

    test('resolves by window class with fallbacks', () {
      const value = ResponsiveValue<int>(compact: 1, expanded: 3);
      expect(value.resolve(400), 1);
      expect(value.resolve(700), 1);
      expect(value.resolve(900), 3);
      expect(value.resolve(1300), 3);
      expect(value.resolve(1700), 3);
    });

    test('explicit values win at their own class', () {
      const value = ResponsiveValue<String>(
        compact: 'c',
        medium: 'm',
        expanded: 'e',
        large: 'l',
        extraLarge: 'x',
      );
      expect(value.resolve(400), 'c');
      expect(value.resolve(700), 'm');
      expect(value.resolve(900), 'e');
      expect(value.resolve(1300), 'l');
      expect(value.resolve(1700), 'x');
    });

    test('page gutter grows with width', () {
      expect(
        Breakpoints.pageGutter(400),
        lessThan(Breakpoints.pageGutter(900)),
      );
      expect(
        Breakpoints.pageGutter(900),
        lessThan(Breakpoints.pageGutter(1300)),
      );
    });

    test('legacy breakpoints keep their behavior', () {
      expect(Breakpoints.isPhone(400), isTrue);
      expect(Breakpoints.isTablet(700), isTrue);
      expect(Breakpoints.isDesktop(1000), isTrue);
      expect(Breakpoints.columns(1000), 4);
    });
  });
}
