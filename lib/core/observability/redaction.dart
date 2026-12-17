/// Removes credentials and personal data from error text before it is stored
/// or shipped anywhere. Conservative on purpose: over-redaction is cheap,
/// a leaked token in a crash log is not.
const String redactedPlaceholder = '[REDACTED]';

final RegExp _bearer = RegExp(
  r'Bearer\s+[A-Za-z0-9._~+/=-]+',
  caseSensitive: false,
);
final RegExp _jwt = RegExp(
  r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+',
);
final RegExp _sensitivePair = RegExp(
  r'(password|passwd|token|secret|authorization|api[_-]?key|access[_-]?token|refresh[_-]?token|mfa[_-]?token|code)'
  r'("?\s*[:=]\s*"?)((?:Bearer\s+)?[^&\s",}]+)',
  caseSensitive: false,
);
final RegExp _email = RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}');

String redactText(String input) {
  return input
      .replaceAllMapped(
        _sensitivePair,
        (match) => '${match[1]}${match[2]}$redactedPlaceholder',
      )
      .replaceAll(_bearer, 'Bearer $redactedPlaceholder')
      .replaceAll(_jwt, '[REDACTED_JWT]')
      .replaceAll(_email, '[REDACTED_EMAIL]');
}

/// Redacts string values recursively. Non-string scalars pass through.
Object? redactValue(Object? value) {
  if (value is String) return redactText(value);
  if (value is Map) {
    return value.map(
      (key, entry) => MapEntry(key.toString(), redactValue(entry)),
    );
  }
  if (value is Iterable) return value.map(redactValue).toList();
  return value;
}
