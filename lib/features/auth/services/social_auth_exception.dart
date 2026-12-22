enum SocialAuthFailureKind { cancelled, failed }

class SocialAuthException implements Exception {
  const SocialAuthException(this.kind, this.message);

  final SocialAuthFailureKind kind;
  final String message;

  @override
  String toString() {
    return 'SocialAuthException(kind: $kind, message: $message)';
  }
}
