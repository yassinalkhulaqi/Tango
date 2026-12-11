import 'package:flutter/material.dart';
import '../a11y/motion_preferences.dart';
import 'app_colors.dart';
import 'app_motion.dart';
import 'app_radius.dart';

/// Visible keyboard-focus treatment shared by every interactive surface.
///
/// The ring keeps a constant 2px inset so gaining focus never shifts layout,
/// animates with the shared `fast` duration, and collapses to an instant
/// change when the user prefers reduced motion.
abstract final class AppFocus {
  static const double ringWidth = 2;
  static const double ringInset = 2;

  static const Color ringColor = AppColors.primaryBlue;
  static const Color transparent = Colors.transparent;

  static BorderSide side(bool focused) =>
      BorderSide(color: focused ? ringColor : transparent, width: ringWidth);

  static Border border(bool focused) => Border.fromBorderSide(side(focused));
}

/// Wraps [child] in a focus ring that appears while keyboard focus is held.
class FocusRing extends StatefulWidget {
  const FocusRing({
    super.key,
    required this.child,
    this.focusNode,
    this.borderRadius = AppRadius.md,
    this.onFocusChange,
  });

  final Widget child;
  final FocusNode? focusNode;
  final double borderRadius;
  final ValueChanged<bool>? onFocusChange;

  @override
  State<FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<FocusRing> {
  late bool _focused = widget.focusNode?.hasFocus ?? false;

  void _handleFocus(bool focused) {
    if (!mounted || focused == _focused) return;
    setState(() => _focused = focused);
    widget.onFocusChange?.call(focused);
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: widget.focusNode,
      skipTraversal: widget.focusNode != null,
      onFocusChange: _handleFocus,
      child: AnimatedContainer(
        duration: AppMotionPreferences.duration(context, AppMotion.fast),
        curve: AppMotionPreferences.curve(context, AppMotion.standard),
        padding: const EdgeInsets.all(AppFocus.ringInset),
        decoration: BoxDecoration(
          border: AppFocus.border(_focused),
          borderRadius: AppRadius.circular(widget.borderRadius),
        ),
        child: widget.child,
      ),
    );
  }
}

/// Ordered keyboard traversal for pages whose visual order should also be the
/// tab order (forms, settings lists). Wrap the scrollable content once.
class AppFocusTraversal extends StatelessWidget {
  const AppFocusTraversal({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: child,
    );
  }
}
