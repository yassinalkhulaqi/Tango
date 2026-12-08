import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Material 3 window size classes.
enum WindowSizeClass { compact, medium, expanded, large, extraLarge }

/// Breakpoint definitions for adaptive layouts.
///
/// Thresholds follow the Material 3 window size classes: [phone] (600) marks
/// the compact/medium boundary, [tablet] (840) medium/expanded and [desktop]
/// (1200) expanded/large.
abstract final class Breakpoints {
  static const double phone = 600;
  static const double tablet = 840;
  static const double desktop = 1200;
  static const double wide = 1600;

  // Legacy helpers - kept for the existing responsive tests.
  static bool isPhone(double width) => width < phone;
  static bool isTablet(double width) => width >= phone && width < tablet;

  /// True from [tablet] upward (historical behavior).
  static bool isDesktop(double width) => width >= tablet;

  // Material 3 window classes.
  static bool isCompact(double width) => width < phone;
  static bool isMedium(double width) => width >= phone && width < tablet;
  static bool isExpanded(double width) => width >= tablet && width < desktop;
  static bool isLarge(double width) => width >= desktop && width < wide;
  static bool isExtraLarge(double width) => width >= wide;

  static WindowSizeClass windowSizeClass(double width) {
    if (width >= wide) return WindowSizeClass.extraLarge;
    if (width >= desktop) return WindowSizeClass.large;
    if (width >= tablet) return WindowSizeClass.expanded;
    if (width >= phone) return WindowSizeClass.medium;
    return WindowSizeClass.compact;
  }

  static int columns(double width) =>
      isDesktop(width) ? 4 : (isTablet(width) ? 3 : 2);

  /// Adaptive page gutter: tight on phones, generous on desktop.
  static double pageGutter(double width) {
    if (width >= desktop) return AppSpacing.huge;
    if (width >= tablet) return AppSpacing.xxxl;
    return AppSpacing.pageGutter;
  }

  static EdgeInsets pagePadding(double width) =>
      EdgeInsets.symmetric(horizontal: pageGutter(width));
}

/// Picks a value per window size class, falling back to the nearest defined
/// value so callers only override what actually changes.
///
/// ```dart
/// const gap = ResponsiveValue<double>(compact: 16, expanded: 32);
/// gap.resolve(width);
/// ```
class ResponsiveValue<T> {
  const ResponsiveValue({
    required this.compact,
    this.medium,
    this.expanded,
    this.large,
    this.extraLarge,
  });

  final T compact;
  final T? medium;
  final T? expanded;
  final T? large;
  final T? extraLarge;

  T resolve(double width) {
    switch (Breakpoints.windowSizeClass(width)) {
      case WindowSizeClass.extraLarge:
        return extraLarge ?? large ?? expanded ?? medium ?? compact;
      case WindowSizeClass.large:
        return large ?? expanded ?? medium ?? compact;
      case WindowSizeClass.expanded:
        return expanded ?? medium ?? compact;
      case WindowSizeClass.medium:
        return medium ?? compact;
      case WindowSizeClass.compact:
        return compact;
    }
  }

  T of(BuildContext context) =>
      resolve(MediaQuery.sizeOf(context).width);
}

/// Rebuilds its child based on the current width breakpoint.
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    super.key,
    required this.phoneBuilder,
    this.tabletBuilder,
    this.desktopBuilder,
  });

  final Widget Function(BuildContext, double) phoneBuilder;
  final Widget Function(BuildContext, double)? tabletBuilder;
  final Widget Function(BuildContext, double)? desktopBuilder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (Breakpoints.isDesktop(width)) {
          return (desktopBuilder ?? tabletBuilder ?? phoneBuilder)(
            context,
            width,
          );
        }
        if (Breakpoints.isTablet(width)) {
          return (tabletBuilder ?? phoneBuilder)(context, width);
        }
        return phoneBuilder(context, width);
      },
    );
  }
}

/// A grid whose column count adapts to available width.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.childAspectRatio = 1,
    this.padding = const EdgeInsets.all(16),
    this.crossAxisSpacing = 12,
    this.mainAxisSpacing = 12,
  });

  final List<Widget> children;
  final double childAspectRatio;
  final EdgeInsetsGeometry padding;
  final double crossAxisSpacing;
  final double mainAxisSpacing;

  static Widget builder({
    required int itemCount,
    required Widget Function(BuildContext, int) itemBuilder,
    double childAspectRatio = 1,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
    double crossAxisSpacing = 12,
    double mainAxisSpacing = 12,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) => GridView.builder(
        padding: padding,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: Breakpoints.columns(constraints.maxWidth),
          childAspectRatio: childAspectRatio,
          crossAxisSpacing: crossAxisSpacing,
          mainAxisSpacing: mainAxisSpacing,
        ),
        itemBuilder: itemBuilder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => GridView.count(
        padding: padding,
        crossAxisCount: Breakpoints.columns(constraints.maxWidth),
        childAspectRatio: childAspectRatio,
        crossAxisSpacing: crossAxisSpacing,
        mainAxisSpacing: mainAxisSpacing,
        children: children,
      ),
    );
  }
}
