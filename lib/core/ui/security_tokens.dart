import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';

abstract final class SecurityTokens {
  static const double otpFieldWidth = 48;
  static const double otpFieldHeight = 56;
  static const double otpFieldGap = 8;
  static const double otpRadius = 14;
  static const double codeTileWidth = 132;
  static const double minTouchTarget = 48;
  static const Duration pressFeedback = AppMotion.fast;
  static const Duration revealFeedback = AppMotion.normal;

  static const Color info = AppColors.primaryBlue;
  static const Color success = AppColors.primaryGreen;
  static const Color warning = AppColors.primaryYellow;
  static const Color danger = AppColors.red;
}

abstract final class SecurityDigits {
  static const String arabicIndic = '٠١٢٣٤٥٦٧٨٩';
  static const String extendedArabicIndic = '۰۱۲۳۴۵۶۷۸۹';

  static String normalize(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        buffer.write(rune - 0x0660);
        continue;
      }
      if (rune >= 0x06F0 && rune <= 0x06F9) {
        buffer.write(rune - 0x06F0);
        continue;
      }
      if (rune >= 48 && rune <= 57) {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  static String grouped(String code) {
    final normalized = normalize(code);
    final buffer = StringBuffer();
    for (var i = 0; i < normalized.length; i++) {
      if (i > 0 && i % 3 == 0) buffer.write('-');
      buffer.write(normalized[i]);
    }
    return buffer.toString();
  }
}
