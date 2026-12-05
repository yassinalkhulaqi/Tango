import 'package:flutter/material.dart';

/// Breakpoint definitions for adaptive layouts.
abstract final class Breakpoints {
  static const double phone = 600;
  static const double tablet = 840;
  static const double desktop = 1200;

  static bool isPhone(double width) => width < phone;
  static bool isTablet(double width) => width >= phone && width < tablet;
  static bool isDesktop(double width) => width >= tablet;

  static int columns(double width) => isDesktop(width)
      ? 4
      : isTablet(width)
      ? 3
      : 2;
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
