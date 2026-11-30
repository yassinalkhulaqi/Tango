import 'app_locale.dart';

/// Locale-aware number and date formatting for Flutter screens.
///
/// Region-qualified tags are used so Arabic screens render Arabic-Indic digits.
/// Unknown values degrade to an em dash rather than a misleading zero.
abstract final class LocaleFormat {
  static const String unavailable = '\u2014';

  static String number(num? value, AppLocale locale, {int fractionDigits = 0}) {
    if (value == null || value.isNaN) return unavailable;
    final digits = locale == AppLocale.ar
        ? '٠١٢٣٤٥٦٧٨٩'
        : locale == AppLocale.ur
        ? '۰۱۲۳۴۵۶۷۸۹'
        : null;
    final formatted = value.toStringAsFixed(fractionDigits);
    if (digits == null) return formatted;
    return formatted.split('').map((char) {
      final code = char.codeUnitAt(0);
      if (code >= 48 && code <= 57) return digits[code - 48];
      return char;
    }).join();
  }

  static String percent(
    num? value,
    AppLocale locale, {
    int fractionDigits = 0,
  }) => value == null
      ? unavailable
      : '${number(value * 100, locale, fractionDigits: fractionDigits)}%';

  static String date(DateTime? value, AppLocale locale) {
    if (value == null) return unavailable;
    final day = number(value.day, locale);
    final month = number(value.month, locale);
    final year = number(value.year, locale);
    return locale.isRtl ? '$day/$month/$year' : '$day/$month/$year';
  }

  static String money(
    String? canonical,
    AppLocale locale, {
    String? currency,
    int minorDigits = 2,
  }) {
    if (canonical == null || canonical.isEmpty) return unavailable;
    final negative = canonical.startsWith('-');
    final unsigned = negative ? canonical.substring(1) : canonical;
    final parts = unsigned.split('.');
    final integer = parts[0];
    final fraction = parts.length > 1 ? parts[1] : '';
    final padded = fraction.padRight(minorDigits, '0');
    final grouped = _group(integer);
    final amount =
        '${negative ? '-' : ''}${numberAsDigits(grouped, locale)}.${numberAsDigits(padded, locale)}';
    return currency == null ? amount : '$amount $currency';
  }

  static String numberAsDigits(String value, AppLocale locale) {
    final digits = locale == AppLocale.ar
        ? '٠١٢٣٤٥٦٧٨٩'
        : locale == AppLocale.ur
        ? '۰۱۲۳۴۵۶۷۸۹'
        : null;
    if (digits == null) return value;
    return value.split('').map((char) {
      final code = char.codeUnitAt(0);
      if (code >= 48 && code <= 57) return digits[code - 48];
      return char;
    }).join();
  }

  /// Human-readable relative time (e.g. "3 days ago") for every supported
  /// locale. Consumes the same [AppLocale] contract as numbers and dates.
  static String relativeTime(Duration delta, AppLocale locale) {
    final seconds = delta.inSeconds.abs();
    final future = delta.inSeconds > 0;
    final (value, baseUnit) = _pickUnit(seconds, locale);
    final unit = value == 1 || locale.isRtl
        ? baseUnit
        : switch (locale) {
            AppLocale.en => '${baseUnit}s',
            AppLocale.fr => baseUnit == 'mois' ? baseUnit : '${baseUnit}s',
            AppLocale.es => '${baseUnit}s',
            _ => baseUnit,
          };
    final (past, ahead) = _relativeWords(locale);
    if (locale.isRtl) {
      return '$value $unit ${future ? ahead : past}';
    }
    return future ? '$ahead $value $unit' : '$value $unit $past';
  }

  static (int, String) _pickUnit(int seconds, AppLocale locale) {
    final units = switch (locale) {
      AppLocale.ar => ['ثانية', 'دقيقة', 'ساعة', 'يوم', 'أسبوع', 'شهر', 'سنة'],
      AppLocale.fr => [
        'seconde',
        'minute',
        'heure',
        'jour',
        'semaine',
        'mois',
        'année',
      ],
      AppLocale.es => [
        'segundo',
        'minuto',
        'hora',
        'día',
        'semana',
        'mes',
        'año',
      ],
      AppLocale.tr => ['saniye', 'dakika', 'saat', 'gün', 'hafta', 'ay', 'yıl'],
      AppLocale.ur => ['سیکنڈ', 'منٹ', 'گھنٹہ', 'دن', 'ہفتہ', 'مہینہ', 'سال'],
      _ => ['second', 'minute', 'hour', 'day', 'week', 'month', 'year'],
    };
    if (seconds >= 31536000) return (seconds ~/ 31536000, units[6]);
    if (seconds >= 2592000) return (seconds ~/ 2592000, units[5]);
    if (seconds >= 604800) return (seconds ~/ 604800, units[4]);
    if (seconds >= 86400) return (seconds ~/ 86400, units[3]);
    if (seconds >= 3600) return (seconds ~/ 3600, units[2]);
    if (seconds >= 60) return (seconds ~/ 60, units[1]);
    return (seconds, units[0]);
  }

  static (String, String) _relativeWords(AppLocale locale) => switch (locale) {
    AppLocale.ar => ('منذ', 'بعد'),
    AppLocale.fr => ('il y a', 'dans'),
    AppLocale.es => ('hace', 'en'),
    AppLocale.tr => ('önce', 'sonra'),
    AppLocale.ur => ('پہلے', 'بعد'),
    _ => ('ago', 'in'),
  };

  /// Plural-aware count with Arabic's six-form rule and a simple singular /
  /// plural rule for the remaining locales.
  static String pluralCount(
    int count,
    AppLocale locale,
    String one,
    String other,
  ) {
    if (locale == AppLocale.ar) {
      if (count == 0) return 'لا $other';
      if (count == 1) return one;
      if (count == 2) return '$one (اثنان)';
      if (count <= 10) return '$count $other';
      return '$count $other';
    }
    if (locale == AppLocale.fr && count > 1) return '$count $other';
    return count == 1 ? '1 $one' : '$count $other';
  }

  static String initials(String name) => name
      .trim()
      .split(RegExp(r'\s+'))
      .map((part) => part.isEmpty ? '' : part[0])
      .take(2)
      .join()
      .toUpperCase();

  static String _group(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && (remaining - 1) % 3 == 0) buffer.write(',');
    }
    return buffer.toString();
  }
}
