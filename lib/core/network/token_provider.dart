abstract interface class TokenProvider {
  String? get accessToken;

  DateTime? get expiresAt;

  bool get isSignedIn;

  Future<bool> refreshToken();
}
