import 'package:flutter/material.dart';

import '../../../core/a11y/motion_preferences.dart';
import '../../../core/theme/app_motion.dart';

/// Tactile press feedback using the shared motion tokens.
///
/// When the platform requests reduced motion the scale animation is skipped
/// entirely and only the tap callback remains.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.96,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.fast);
    _scale = Tween<double>(
      begin: 1.0,
      end: widget.scale,
    ).animate(CurvedAnimation(parent: _controller, curve: AppMotion.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animate = AppMotionPreferences.animate(context);

    return GestureDetector(
      onTapDown: animate ? (_) => _controller.forward() : null,
      onTapUp: animate ? (_) => _controller.reverse() : null,
      onTapCancel: animate ? () => _controller.reverse() : null,
      onTap: widget.onTap,
      child: animate
          ? AnimatedBuilder(
              animation: _scale,
              builder: (context, _) =>
                  Transform.scale(scale: _scale.value, child: widget.child),
            )
          : widget.child,
    );
  }
}

/// One-shot fade/slide reveal with a staggered index-based delay.
///
/// Respects reduced-motion preferences by showing the child immediately.
class StaggerIn extends StatefulWidget {
  const StaggerIn({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<StaggerIn> createState() => _StaggerInState();
}

class _StaggerInState extends State<StaggerIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.normal);
    final delay = (widget.index * 80).clamp(0, AppMotion.maxAnimationTime);
    _fade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(
          delay / (delay + AppMotion.normal.inMilliseconds),
          1.0,
          curve: AppMotion.easeOut,
        ),
      ),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: AppMotion.easeOut));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotionPreferences.reduced(context)) return widget.child;
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
