enum ApiFailureKind {
  validation,
  unauthorized,
  forbiddenAdmin,
  forbiddenDisabled,
  forbidden,
  facebookEmailRequired,
  rateLimited,
  unavailable,
  network,
  malformed,
  cancelled,
  unknown,
}

class ApiException implements Exception {
  const ApiException({
    required this.kind,
    required this.message,
    this.status,
    this.code,
    this.timedOut = false,
  });

  final ApiFailureKind kind;
  final String message;
  final int? status;
  final String? code;
  final bool timedOut;

  bool get isNetworkFailure {
    if (kind == ApiFailureKind.cancelled) {
      return false;
    }
    return kind == ApiFailureKind.network ||
        timedOut ||
        kind == ApiFailureKind.unavailable ||
        kind == ApiFailureKind.rateLimited ||
        (status != null && status! >= 500);
  }

  @override
  String toString() {
    return 'ApiException(kind: $kind, status: $status, message: $message)';
  }
}
