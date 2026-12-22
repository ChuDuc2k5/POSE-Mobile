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
  unknown,
}

class ApiException implements Exception {
  const ApiException({
    required this.kind,
    required this.message,
    this.status,
    this.code,
  });

  final ApiFailureKind kind;
  final String message;
  final int? status;
  final String? code;

  bool get isNetworkFailure {
    return kind == ApiFailureKind.network ||
        kind == ApiFailureKind.unavailable ||
        kind == ApiFailureKind.rateLimited ||
        (status != null && status! >= 500);
  }

  @override
  String toString() {
    return 'ApiException(kind: $kind, status: $status, message: $message)';
  }
}
