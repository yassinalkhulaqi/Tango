import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/a11y/motion_preferences.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';

/// A tab bar whose selection indicator slides between equally sized tabs.
///
/// Tabs share the available width, so the indicator can be positioned from the
/// selected index alone. The widget honours reduced-motion preferences and
/// exposes each tab to assistive technology with an explicit selected state.
class AnimatedTabBar extends StatelessWidget {
  const AnimatedTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    this.height = 44,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final animate = AppMotionPreferences.animate(context);
    final indicatorWidthFactor = 0.7;

    return Semantics(
      label: 'Tabs',
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final tabWidth = constraints.maxWidth / tabs.length;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: animate ? AppMotion.snappy : Duration.zero,
                  curve: AppEasing.spring,
                  left:
                      selectedIndex * tabWidth +
                      tabWidth * (1 - indicatorWidthFactor) / 2,
                  bottom: 0,
                  width: tabWidth * indicatorWidthFactor,
                  height: 3,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                      borderRadius: AppRadius.circular(AppRadius.sm),
                    ),
                  ),
                ),
                Row(
                  children: List.generate(tabs.length, (index) {
                    final selected = index == selectedIndex;
                    return Expanded(
                      child: Semantics(
                        button: true,
                        selected: selected,
                        child: InkWell(
                          onTap: selected
                              ? null
                              : () {
                                  HapticFeedback.selectionClick();
                                  onChanged(index);
                                },
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: animate
                                  ? AppMotion.fast
                                  : Duration.zero,
                              style: AppTextStyles.labelMedium.copyWith(
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? AppColors.primaryBlue
                                    : AppColors.textSecondary,
                              ),
                              child: Text(tabs[index]),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
