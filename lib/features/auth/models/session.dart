import 'role.dart';
import 'user.dart';

typedef Clock = DateTime Function();

class Session {
  const Session({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.role,
    required this.user,
  });
  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;
  final UserRole role;
  final AuthUser user;
  factory Session.fromJson(Map<String, dynamic> json) {
    final Object? accessToken = json['accessToken'];
    final Object? refreshToken = json['refreshToken'];
    final Object? expiresAt = json['expiresAt'];
    final Object? user = json['user'];
    if (accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty ||
        expiresAt is! String ||
        user is! Map) {
      throw const FormatException('Invalid session');
    }
    final DateTime parsedExpiry;
    try {
      parsedExpiry = DateTime.parse(expiresAt).toUtc();
    } on FormatException {
      throw const FormatException('Invalid session expiry');
    }
    return Session(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: parsedExpiry,
      role: roleFromJson(json['role']),
      user: AuthUser.fromJson(Map<String, dynamic>.from(user)),
    );
  }

  factory Session.fromApi(Map<String, dynamic> json, {Clock now = _now}) {
    final Object? accessToken = json['accessToken'];
    final Object? refreshToken = json['refreshToken'];
    final Object? expiresIn = json['expiresIn'];
    final Object? user = json['user'];
    if (accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty ||
        expiresIn is! num ||
        !expiresIn.isFinite ||
        expiresIn <= 0 ||
        user is! Map) {
      throw const FormatException('Invalid response');
    }
    return Session(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: now().toUtc().add(
        Duration(milliseconds: (expiresIn * 1000).round()),
      ),
      role: roleFromJson(json['role']),
      user: AuthUser.fromJson(Map<String, dynamic>.from(user)),
    );
  }
  Map<String, dynamic> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'expiresAt': expiresAt.toUtc().toIso8601String(),
    'role': roleToJson(role),
    'user': user.toJson(),
  };
  bool needsRefreshAt(DateTime now) {
    return expiresAt.isBefore(now.toUtc().add(const Duration(seconds: 60)));
  }

  @override
  String toString() =>
      'Session(user: ${user.email}, role: ${roleToJson(role)})';

  static DateTime _now() {
    return DateTime.now().toUtc();
  }
}
