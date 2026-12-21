/// Defines the high-level error categories used throughout the application.
enum AppExceptionType {
  validation,
  unauthorized,
  forbidden,
  notFound,
  network,
  timeout,
  certificate,
  cancelled,
  server,
  invalidResponse,
  unknown,
}

/// Represents a typed application error that can be localized in the UI.
class AppException implements Exception {
  final AppExceptionType type;
  final String messageKey;
  final int? statusCode;
  final String? serverMessage;
  final Object? cause;

  /// Stable machine-readable identifier from the API envelope
  /// (for example CAPTCHA_REQUIRED, AUTH_RATE_LIMITED, CAPTCHA_INVALID).
  /// Clients branch on this code, never on localized message text.
  final String? errorCode;

  const AppException({
    required this.type,
    required this.messageKey,
    this.statusCode,
    this.serverMessage,
    this.cause,
    this.errorCode,
  });

  bool get isSessionExpired =>
      type == AppExceptionType.unauthorized && messageKey == 'session_expired';

  bool get requiresCaptchaChallenge =>
      errorCode == 'CAPTCHA_REQUIRED' || errorCode == 'CAPTCHA_INVALID';

  bool get canUseCachedData {
    return type == AppExceptionType.network ||
        type == AppExceptionType.timeout ||
        type == AppExceptionType.server;
  }

  @override
  String toString() => serverMessage?.trim().isNotEmpty == true
      ? serverMessage!.trim()
      : messageKey;
}
