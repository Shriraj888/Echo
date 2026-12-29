/// Machine-readable error categories aligned with Echo's documentation.
enum EchoErrorCode {
  validationError,
  permissionMissing,
  permissionRevoked,
  collectorUnavailable,
  unauthenticated,
  forbidden,
  voiceNotFound,
  consentRequired,
  rateLimited,
  providerUnavailable,
  providerTimeout,
  transcriptionFailed,
  classificationUnavailable,
  internalError,
}

final class EchoError implements Exception {
  const EchoError({
    required this.code,
    required this.message,
    this.retryable = false,
  });

  final EchoErrorCode code;
  final String message;
  final bool retryable;

  @override
  String toString() => 'EchoError(${code.name}: $message)';
}
