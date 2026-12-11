import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_radius.dart';
import '../core/theme/app_text_styles.dart';

/// Assembles the single Material 3 theme used by every Tango route.
///
/// Component themes are configured here so feature widgets inherit consistent
/// colors, shapes, typography and motion instead of restyling Material widgets
/// one screen at a time.
ThemeData buildAppTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.primaryBlue,
    onPrimary: AppColors.onAccent,
    primaryContainer: AppColors.primaryBlueDark,
    onPrimaryContainer: AppColors.onAccent,
    secondary: AppColors.primaryYellow,
    onSecondary: Color(0xFF1A1300),
    secondaryContainer: AppColors.primaryYellowDark,
    onSecondaryContainer: AppColors.onAccent,
    tertiary: AppColors.purple,
    onTertiary: AppColors.onAccent,
    error: AppColors.danger,
    onError: AppColors.onAccent,
    errorContainer: Color(0xFF3B1212),
    onErrorContainer: AppColors.danger,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    surfaceContainerHighest: AppColors.surfaceLight,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.outline,
    outlineVariant: AppColors.divider,
    shadow: Colors.black,
    scrim: AppColors.scrim,
    inverseSurface: AppColors.textPrimary,
    onInverseSurface: AppColors.background,
    inversePrimary: AppColors.primaryBlueDark,
  );

  final textTheme = AppTextStyles.textTheme.apply(
    bodyColor: AppColors.textPrimary,
    displayColor: AppColors.textPrimary,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    canvasColor: AppColors.background,
    dividerColor: AppColors.divider,
    textTheme: textTheme,
    primaryTextTheme: textTheme.apply(fontFamily: AppTextStyles.fontFamily),
    iconTheme: const IconThemeData(color: AppColors.textSecondary, size: 24),
    visualDensity: VisualDensity.standard,
    // Keyboard/pointer feedback shares the accent so focus, hover and splash
    // read as one interaction language across every Material surface.
    focusColor: Color(0x1F38BDF8),
    hoverColor: Color(0x1438BDF8),
    splashColor: Color(0x2638BDF8),
    highlightColor: Color(0x1A38BDF8),
  );

  final roundedButton = RoundedRectangleBorder(
    borderRadius: AppRadius.circular(AppRadius.lg),
  );

  return base.copyWith(
    // App bars ---------------------------------------------------------------
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: AppTextStyles.titleMedium,
      iconTheme: IconThemeData(color: AppColors.textPrimary),
      actionsIconTheme: IconThemeData(color: AppColors.textPrimary),
    ),

    // Cards ------------------------------------------------------------------
    cardTheme: CardThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.card,
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
    ),

    // Buttons ----------------------------------------------------------------
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: AppColors.onAccent,
        disabledBackgroundColor: AppColors.disabledFill,
        disabledForegroundColor: AppColors.textMuted,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: roundedButton,
        textStyle: AppTextStyles.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        disabledForegroundColor: AppColors.textMuted,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        side: const BorderSide(color: AppColors.cardBorder, width: 1.5),
        shape: roundedButton,
        textStyle: AppTextStyles.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryBlue,
        disabledForegroundColor: AppColors.textMuted,
        minimumSize: const Size(48, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: roundedButton,
        textStyle: AppTextStyles.labelLarge,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.textSecondary,
        disabledForegroundColor: AppColors.textMuted,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.circular(AppRadius.md),
        ),
      ),
    ),

    // Inputs -----------------------------------------------------------------
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: AppTextStyles.bodyMedium.withColor(AppColors.textMuted),
      labelStyle: AppTextStyles.labelMedium.withColor(AppColors.textMuted),
      floatingLabelStyle: AppTextStyles.labelMedium.withColor(
        AppColors.primaryBlue,
      ),
      errorStyle: AppTextStyles.bodySmall.withColor(AppColors.danger),
      border: OutlineInputBorder(
        borderRadius: AppRadius.field,
        borderSide: const BorderSide(color: AppColors.cardBorder, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.field,
        borderSide: const BorderSide(color: AppColors.cardBorder, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.field,
        borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AppRadius.field,
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: AppRadius.field,
        borderSide: const BorderSide(color: AppColors.danger, width: 2),
      ),
    ),

    // Dialogs, sheets and menus ----------------------------------------------
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
      titleTextStyle: AppTextStyles.titleMedium,
      contentTextStyle: AppTextStyles.bodyMedium,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.sheet),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surfaceLight,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.md),
      ),
      textStyle: AppTextStyles.bodyMedium.withColor(AppColors.textPrimary),
    ),

    // Feedback ---------------------------------------------------------------
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.surfaceLight,
      contentTextStyle: AppTextStyles.bodyMedium.withColor(
        AppColors.textPrimary,
      ),
      actionTextColor: AppColors.primaryBlue,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.md),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: AppRadius.circular(AppRadius.sm),
      ),
      textStyle: AppTextStyles.labelSmall.withColor(AppColors.textPrimary),
      waitDuration: AppMotion.slow,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primaryBlue,
      linearTrackColor: Color(0x14181924),
      circularTrackColor: AppColors.surfaceLight,
    ),

    // Composition ------------------------------------------------------------
    dividerTheme: const DividerThemeData(
      color: AppColors.divider,
      thickness: 1,
      space: 1,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surfaceLight,
      selectedColor: AppColors.primaryBlue.withValues(alpha: 0.18),
      disabledColor: AppColors.surface,
      labelStyle: AppTextStyles.labelMedium.withColor(AppColors.textPrimary),
      secondaryLabelStyle: AppTextStyles.labelMedium.withColor(
        AppColors.primaryBlue,
      ),
      side: const BorderSide(color: AppColors.cardBorder),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.pill),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: AppColors.textSecondary,
      textColor: AppColors.textPrimary,
      subtitleTextStyle: AppTextStyles.bodySmall,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.md),
      ),
      minVerticalPadding: 12,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.primaryBlue.withValues(alpha: 0.16),
      elevation: 0,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => AppTextStyles.labelSmall.copyWith(
          color: states.contains(WidgetState.selected)
              ? AppColors.primaryBlue
              : AppColors.textMuted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected)
              ? AppColors.primaryBlue
              : AppColors.textMuted,
        ),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: AppColors.primaryBlue,
      unselectedLabelColor: AppColors.textMuted,
      labelStyle: AppTextStyles.labelLarge,
      unselectedLabelStyle: AppTextStyles.labelLarge,
      indicatorColor: AppColors.primaryBlue,
      dividerColor: AppColors.divider,
      indicatorSize: TabBarIndicatorSize.label,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.primaryBlue,
      inactiveTrackColor: AppColors.surfaceLight,
      thumbColor: AppColors.primaryBlue,
      overlayColor: AppColors.primaryBlue.withValues(alpha: 0.16),
      trackHeight: 4,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.onAccent
            : AppColors.textMuted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.primaryBlue
            : AppColors.surfaceLight,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(AppColors.cardBorder),
    ),
  );
}

/// Monospace text style for code surfaces.
TextStyle codeStyle({double size = 14, FontWeight? weight, Color? color}) =>
    TextStyle(
      fontFamily: AppTextStyles.monoFontFamily,
      fontSize: size,
      fontWeight: weight,
      color: color ?? AppColors.textPrimary,
    );
