import 'package:flutter/material.dart';

/// Tango's single source of color truth.
///
/// Two layers live here:
///  * the raw palette (backgrounds, accents, semantics), and
///  * a semantic layer ([success], [warning], [danger], [onSurface] ...) that
///    feature code should prefer, so a palette change touches one file.
abstract final class AppColors {
  // ---------------------------------------------------------------------------
  // Backgrounds & surfaces
  // ---------------------------------------------------------------------------

  /// Deep space background used behind every route.
  static const Color background = Color(0xFF070A0F);

  /// Default card / sheet surface.
  static const Color surface = Color(0xFF0F141C);

  /// Raised surface for nested content (chips, inputs, tiles).
  static const Color surfaceLight = Color(0xFF19202B);

  /// Glassmorphism backdrop for blurred overlays.
  static const Color glassBackground = Color(0x0F19212C);

  /// Hairline outline used on cards, inputs and dividers.
  static const Color outline = Color(0xFF1E293B);

  /// Backdrop behind modals and dialogs.
  static const Color scrim = Color(0x99000000);

  // ---------------------------------------------------------------------------
  // Brand accents
  // ---------------------------------------------------------------------------

  /// Electric sky blue - primary brand accent.
  static const Color primaryBlue = Color(0xFF38BDF8);
  static const Color primaryBlueDark = Color(0xFF0284C7);

  /// Neon yellow - reward / XP accent.
  static const Color primaryYellow = Color(0xFFFACC15);
  static const Color primaryYellowDark = Color(0xFFCA8A04);

  // ---------------------------------------------------------------------------
  // Semantic colors
  // ---------------------------------------------------------------------------

  /// Positive feedback: completed lessons, saved state, success toasts.
  static const Color success = Color(0xFF4ADE80);

  /// Caution: streaks at risk, soft warnings, pending sync.
  static const Color warning = Color(0xFFFB923C);

  /// Informational highlights: tips, hints, neutral badges.
  static const Color info = Color(0xFF22D3EE);

  /// Destructive: errors, failed requests, dangerous actions.
  static const Color danger = Color(0xFFF87171);

  // Legacy aliases kept for the existing feature widgets.
  static const Color green = success;
  static const Color purple = Color(0xFFA855F7);
  static const Color orange = warning;
  static const Color cyan = info;
  static const Color pink = Color(0xFFF472B6);
  static const Color red = danger;
  static const Color primaryRed = red;

  // Primary-prefixed aliases used across feature widgets.
  static const Color primaryGreen = green;
  static const Color primaryOrange = orange;
  static const Color primaryPurple = purple;
  static const Color primaryCyan = cyan;

  // ---------------------------------------------------------------------------
  // Text & content
  // ---------------------------------------------------------------------------

  static const Color textPrimary = Color(0xFFF8FAFC); // Clean crisp white
  static const Color textSecondary = Color(0xFF94A3B8); // Muted slate
  // Low priority slate. Chosen so it still clears WCAG AA (4.5:1) on every
  // dark surface (background, surface, surfaceLight), not just on black.
  static const Color textMuted = Color(0xFF7C8BA1);

  /// Text/icon color placed on brand gradients and solid accents.
  static const Color onAccent = Colors.white;

  /// Convenience aliases for the Material color roles.
  static const Color onSurface = textPrimary;
  static const Color onSurfaceMuted = textSecondary;

  // ---------------------------------------------------------------------------
  // Borders & dividers
  // ---------------------------------------------------------------------------

  static const Color divider = outline;
  static const Color cardBorder = outline;

  // ---------------------------------------------------------------------------
  // Gradients
  // ---------------------------------------------------------------------------

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF38BDF8), Color(0xFF818CF8)], // Sky blue to indigo
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient yellowGradient = LinearGradient(
    colors: [Color(0xFFFACC15), Color(0xFFF97316)], // Gold to orange
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient neonPurpleGradient = LinearGradient(
    colors: [Color(0xFFA855F7), Color(0xFFEC4899)], // Neon purple to pink
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient glassBorderGradient = LinearGradient(
    colors: [
      Color(0x3338BDF8), // 20% Sky blue
      Color(0x11818CF8), // 7% Indigo
      Color(0x05FACC15), // 2% Gold
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFF070A0F), Color(0xFF0C111A), Color(0xFF080D14)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Convenience gradients.
  static const LinearGradient blueGradient = LinearGradient(
    colors: [Color(0xFF38BDF8), Color(0xFF818CF8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient greenGradient = LinearGradient(
    colors: [Color(0xFF4ADE80), Color(0xFF22C55E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// Tints a color, preferring the modern wide-gamut API when available.
  static Color alpha(Color color, double opacity) =>
      color.withValues(alpha: opacity.clamp(0.0, 1.0));

  /// A translucent version of the card border, used for disabled fills.
  static Color get disabledFill => cardBorder.withValues(alpha: 0.4);
}
