import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/session.dart';

class AuthApiService {
  AuthApiService(this.client, {this.clock = _now});

  final ApiClient client;
  final Clock clock;

  Future<Session> signIn(String email, String password) {
    return _session('/auth/mobile/signin', <String, dynamic>{
      'email': email.trim().toLowerCase(),
      'password': password,
    });
  }

  Future<Session> google(String idToken) {
    return _session('/auth/mobile/google', <String, dynamic>{
      'idToken': idToken,
      'acceptTerms': true,
    });
  }

  Future<Session> facebook(String code, String verifier) {
    return _session('/auth/mobile/facebook', <String, dynamic>{
      'code': code,
      'codeVerifier': verifier,
    });
  }

  Future<String> facebookStart(String challenge) async {
    final Map<String, dynamic> data = await client.post(
      '/auth/mobile/facebook-start',
      body: <String, dynamic>{'codeChallenge': challenge, 'acceptTerms': true},
    );
    return _messageOrValue(data, 'url');
  }

  Future<Session> refresh(String refreshToken) {
    return _session('/auth/mobile/refresh', <String, dynamic>{
      'refreshToken': refreshToken,
    });
  }

  Future<String> signOut(String accessToken) async {
    final Map<String, dynamic> data = await client.post(
      '/auth/mobile/signout',
      tokenOverride: accessToken,
    );
    return _messageOrValue(data, 'message');
  }

  Future<String> signUp({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final Map<String, dynamic> data = await client.post(
      '/auth/signup',
      body: <String, dynamic>{
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
        'confirmPassword': confirmPassword,
        'acceptTerms': true,
      },
    );
    return _messageOrValue(data, 'message');
  }

  Future<String> resend(String email) async {
    final Map<String, dynamic> data = await client.post(
      '/auth/resend',
      body: <String, dynamic>{'email': email.trim().toLowerCase()},
    );
    return _messageOrValue(data, 'message');
  }

  Future<String> forgot(String email) async {
    final Map<String, dynamic> data = await client.post(
      '/auth/forgot-password',
      body: <String, dynamic>{'email': email.trim().toLowerCase()},
    );
    return _messageOrValue(data, 'message');
  }

  Future<Session> _session(String path, Map<String, dynamic> body) async {
    final Map<String, dynamic> data = await client.post(path, body: body);
    try {
      return Session.fromApi(data, now: clock);
    } on FormatException {
      throw const ApiException(
        kind: ApiFailureKind.malformed,
        message: 'Dữ liệu phiên đăng nhập không hợp lệ.',
      );
    }
  }

  String _messageOrValue(Map<String, dynamic> data, String key) {
    final Object? value = data[key];
    if (value is String && value.isNotEmpty) {
      return value;
    }
    throw const ApiException(
      kind: ApiFailureKind.malformed,
      message: 'Dữ liệu từ máy chủ không hợp lệ.',
    );
  }

  static DateTime _now() {
    return DateTime.now().toUtc();
  }
}
