import 'package:flutter/material.dart';

/// RTL-aware layout primitives backed by the ambient [Directionality].
///
/// Every widget here resolves physical directions from [TextDirection], so
/// Arabic and Urdu screens mirror without per-screen conditionals. Import the
/// canonical barrel (`core/ui/design_system.dart`) to use them in features.
class MirroredPadding extends StatelessWidget {
  const MirroredPadding({
    super.key,
    required this.child,
    this.start = 0,
    this.end = 0,
    this.vertical = 0,
  });

  final Widget child;
  final double start;
  final double end;
  final double vertical;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Padding(
      padding: EdgeInsets.only(
        left: rtl ? end : start,
        right: rtl ? start : end,
        top: vertical,
        bottom: vertical,
      ),
      child: child,
    );
  }
}

/// A row that reverses its children order in RTL while keeping logical meaning.
class MirroredRow extends StatelessWidget {
  const MirroredRow({
    super.key,
    required this.children,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.spacing = 0,
  });

  final List<Widget> children;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final ordered = rtl ? children.reversed.toList() : children;
    return Row(
      mainAxisAlignment: mainAxisAlignment,
      crossAxisAlignment: crossAxisAlignment,
      children: spacing > 0
          ? List.generate(ordered.length * 2 - 1, (i) {
              if (i.isOdd) return SizedBox(width: spacing);
              return ordered[i ~/ 2];
            })
          : ordered,
    );
  }
}

/// An icon that flips horizontally for directional glyphs in RTL.
class MirroredIcon extends StatelessWidget {
  const MirroredIcon(
    this.icon, {
    super.key,
    this.size = 24,
    this.color,
    this.flipInRtl = true,
  });

  final IconData icon;
  final double size;
  final Color? color;
  final bool flipInRtl;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final child = Icon(icon, size: size, color: color);
    if (rtl && flipInRtl) return Transform.scale(scaleX: -1, child: child);
    return child;
  }
}

/// A card whose accent edge follows the reading direction.
class MirroredAccentCard extends StatelessWidget {
  const MirroredAccentCard({
    super.key,
    required this.child,
    required this.accent,
    this.accentWidth = 3,
  });

  final Widget child;
  final Color accent;
  final double accentWidth;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: rtl
              ? BorderSide.none
              : BorderSide(color: accent, width: accentWidth),
          right: rtl
              ? BorderSide(color: accent, width: accentWidth)
              : BorderSide.none,
        ),
      ),
      child: child,
    );
  }
}

/// A tab bar that mirrors from the ambient direction.
///
/// [TabBar] already mirrors its layout from [Directionality]; reversing the
/// tabs here would flip them twice and break RTL order.
class MirroredTabBar extends StatelessWidget {
  const MirroredTabBar({
    super.key,
    required this.tabs,
    required this.controller,
  });

  final List<Widget> tabs;
  final TabController controller;

  @override
  Widget build(BuildContext context) {
    return TabBar(controller: controller, tabs: tabs);
  }
}

/// A navigation row whose children follow the ambient reading direction.
class MirroredNavRow extends StatelessWidget {
  const MirroredNavRow({
    super.key,
    required this.children,
    this.mainAxisAlignment = MainAxisAlignment.spaceBetween,
  });

  final List<Widget> children;
  final MainAxisAlignment mainAxisAlignment;

  @override
  Widget build(BuildContext context) {
    return Row(
      textDirection: Directionality.of(context),
      mainAxisAlignment: mainAxisAlignment,
      children: children,
    );
  }
}

/// A bottom sheet whose padding is resolved from the reading direction.
class MirroredBottomSheet extends StatelessWidget {
  const MirroredBottomSheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: rtl ? padding.right : padding.left,
          right: rtl ? padding.left : padding.right,
          top: padding.top,
          bottom: padding.bottom,
        ),
        child: child,
      ),
    );
  }
}
