class Profile {
  const Profile({
    required this.name,
    required this.phone,
    required this.phoneVerified,
    required this.notificationsEnabled,
    this.avatarPath,
    this.avatarUrl,
    required this.version,
    this.updatedAt,
  });

  final String name;
  final String phone;
  final bool phoneVerified;
  final bool notificationsEnabled;
  final String? avatarPath;
  final String? avatarUrl;
  final int version;
  final DateTime? updatedAt;

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      name: _string(json['name']),
      phone: _string(json['phone']),
      phoneVerified:
          json['phoneVerified'] == true || json['phone_verified'] == true,
      notificationsEnabled:
          json['notificationsEnabled'] == true ||
          json['notifications_enabled'] == true,
      avatarPath: _nullableString(json['avatarPath'] ?? json['avatar_path']),
      avatarUrl: _nullableString(json['avatarUrl'] ?? json['avatar_url']),
      version: _int(json['version']),
      updatedAt: _date(json['updatedAt'] ?? json['updated_at']),
    );
  }

  Profile copyWith({
    String? name,
    String? phone,
    bool? phoneVerified,
    bool? notificationsEnabled,
    String? avatarPath,
    String? avatarUrl,
    int? version,
    DateTime? updatedAt,
  }) {
    return Profile(
      name: name ?? this.name,
      phone: phone ?? this.phone,
      phoneVerified: phoneVerified ?? this.phoneVerified,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      avatarPath: avatarPath ?? this.avatarPath,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static String _string(Object? value) => value is String ? value : '';
  static String? _nullableString(Object? value) =>
      value is String ? value : null;
  static int _int(Object? value) => value is num ? value.toInt() : 0;
  static DateTime? _date(Object? value) {
    return value is String ? DateTime.tryParse(value) : null;
  }
}

class ProfileResult {
  const ProfileResult({
    required this.profile,
    this.history = const <dynamic>[],
    this.message = '',
  });

  final Profile profile;
  final List<dynamic> history;
  final String message;

  factory ProfileResult.fromJson(Map<String, dynamic> json) {
    final Object? value = json['profile'];
    if (value is! Map) throw const FormatException('Invalid profile response');
    return ProfileResult(
      profile: Profile.fromJson(Map<String, dynamic>.from(value)),
      history: json['history'] is List
          ? List<dynamic>.unmodifiable(json['history'] as List)
          : const <dynamic>[],
      message: json['message'] is String ? json['message'] as String : '',
    );
  }
}

class PhoneVerified {
  const PhoneVerified({required this.message, required this.profile});

  final String message;
  final Profile profile;

  factory PhoneVerified.fromJson(Map<String, dynamic> json) {
    final Object? value = json['profile'];
    if (value is! Map) throw const FormatException('Invalid phone response');
    return PhoneVerified(
      message: json['message'] is String ? json['message'] as String : '',
      profile: Profile.fromJson(Map<String, dynamic>.from(value)),
    );
  }
}

class ContactConsent {
  const ContactConsent({required this.purpose, required this.granted});

  final String purpose;
  final bool granted;

  factory ContactConsent.fromJson(Map<String, dynamic> json) => ContactConsent(
    purpose: json['purpose'] is String ? json['purpose'] as String : '',
    granted: json['granted'] == true,
  );
}

class ContactConsents {
  const ContactConsents({
    required this.phoneVerified,
    required this.purposes,
    this.history = const <dynamic>[],
  });

  final bool phoneVerified;
  final List<ContactConsent> purposes;
  final List<dynamic> history;

  factory ContactConsents.fromJson(Map<String, dynamic> json) =>
      ContactConsents(
        phoneVerified:
            json['phone_verified'] == true || json['phoneVerified'] == true,
        purposes:
            (json['purposes'] is List ? json['purposes'] as List : const [])
                .whereType<Map>()
                .map(
                  (Map item) =>
                      ContactConsent.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList(growable: false),
        history: json['history'] is List
            ? List<dynamic>.unmodifiable(json['history'] as List)
            : const [],
      );
}

class MarketingEmail {
  const MarketingEmail({
    required this.enabled,
    required this.behaviorEnabled,
    required this.email,
  });

  final bool enabled;
  final bool behaviorEnabled;
  final String email;

  factory MarketingEmail.fromJson(Map<String, dynamic> json) => MarketingEmail(
    enabled: json['enabled'] == true,
    behaviorEnabled:
        json['behavior_enabled'] == true || json['behaviorEnabled'] == true,
    email: json['email'] is String ? json['email'] as String : '',
  );
}
