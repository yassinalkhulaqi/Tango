import '../localization/app_localizations.dart';

/// A Flutter form validator: returns an error message or null when valid.
typedef AppValidator = String? Function(String? value);

/// Shared, localized form validators.
///
/// Every rule returns a message from [AppLocalizations] so auth, profile and
/// settings forms speak the same language in all six locales instead of each
/// page inventing its own English strings.
abstract final class AppValidators {
  static final RegExp _emailPattern = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  /// Runs [validators] in order and returns the first failure.
  static AppValidator compose(List<AppValidator> validators) {
    return (value) {
      for (final validator in validators) {
        final error = validator(value);
        if (error != null) return error;
      }
      return null;
    };
  }

  static AppValidator required(AppLocalizations l10n, {String? message}) {
    return (value) => (value == null || value.trim().isEmpty)
        ? (message ?? l10n.fieldRequired)
        : null;
  }

  static AppValidator email(AppLocalizations l10n) {
    return (value) {
      final text = value?.trim() ?? '';
      if (text.isEmpty) return l10n.fieldRequired;
      return _emailPattern.hasMatch(text) ? null : l10n.invalidEmail;
    };
  }

  static AppValidator password(AppLocalizations l10n, {int minLength = 8}) {
    return (value) {
      final text = value ?? '';
      if (text.isEmpty) return l10n.fieldRequired;
      return text.length < minLength ? l10n.passwordTooShort : null;
    };
  }

  static AppValidator displayName(AppLocalizations l10n) {
    return (value) {
      final text = value?.trim() ?? '';
      if (text.isEmpty) return l10n.fieldRequired;
      return text.length < 2 ? l10n.displayNameTooShort : null;
    };
  }

  /// Confirms [current] matches another field, e.g. a password confirmation.
  static AppValidator matches(
    AppLocalizations l10n,
    String Function() current,
  ) {
    return (value) =>
        (value ?? '') == current() ? null : l10n.passwordsMismatch;
  }
}
