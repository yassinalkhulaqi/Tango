import '../localization/app_localizations.dart';

class ApiException implements Exception {
  final String code;
  final String message;
  final int? statusCode;
  final Object? details;

  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.details,
  });

  factory ApiException.fromJson(Map<String, dynamic> json, {int? statusCode}) {
    final error = json['error'];
    if (error is Map<String, dynamic>) {
      return ApiException(
        code: '${error['code'] ?? 'unknown'}',
        message: '${error['message'] ?? 'Something went wrong.'}',
        statusCode: statusCode,
        details: error['details'],
      );
    }
    return ApiException(
      code: 'unknown',
      message: '${json['message'] ?? 'Something went wrong.'}',
      statusCode: statusCode,
    );
  }

  /// Localized user-facing message for known error codes; falls back to the
  /// server-provided [message] for codes without a dedicated translation.
  String localizedMessage(AppLocalizations l10n) {
    switch (code) {
      case 'bad_response':
        return l10n.badResponse;
      case 'network_timeout':
        return l10n.networkTimeout;
      case 'network_unreachable' || 'network_error':
        return l10n.networkUnreachable;
      case 'INVALID_REFRESH_TOKEN':
        return l10n.sessionExpired;
      case 'INVALID_CREDENTIALS':
        return l10n.invalidCredentials;
      case 'EMAIL_IN_USE':
        return l10n.emailInUse;
      case 'VALIDATION_ERROR':
        return l10n.validationError;
      default:
        return message;
    }
  }

  @override
  String toString() => 'ApiException($code): $message';
}
