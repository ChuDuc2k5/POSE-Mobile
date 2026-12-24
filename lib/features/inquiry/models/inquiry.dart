enum InquiryStatus {
  received('Đã tiếp nhận'),
  needsReview('Chờ kiểm tra'),
  pendingVerification('Chờ xác minh số'),
  unknown('Đã gửi');

  const InquiryStatus(this.label);

  final String label;

  static InquiryStatus fromJson(Object? value) => switch (value) {
    'Received' => InquiryStatus.received,
    'NeedsReview' => InquiryStatus.needsReview,
    'PendingVerification' => InquiryStatus.pendingVerification,
    _ => InquiryStatus.unknown,
  };
}

/// A request for advice sent from the assistant, a booking or the website.
class Inquiry {
  const Inquiry({
    required this.id,
    required this.createdAt,
    required this.status,
    this.propertyId,
    this.propertyName,
    this.phone = '',
    this.email = '',
    this.preferredTime = '',
    this.message = '',
  });

  final String id;
  final DateTime createdAt;
  final InquiryStatus status;
  final String? propertyId;
  final String? propertyName;
  final String phone;
  final String email;
  final String preferredTime;
  final String message;

  String get title => propertyName ?? 'Tư vấn theo nhu cầu';

  /// The same short code the website shows.
  String get code => id.length > 8 ? id.substring(0, 8) : id;

  static Inquiry? fromJson(Map<String, dynamic> json) {
    final Object? id = json['id'];
    final DateTime? createdAt = DateTime.tryParse(_text(json['created_at']));
    if (id is! String || id.isEmpty || createdAt == null) return null;
    final String propertyId = _text(json['property_id']);
    final String propertyName = _text(json['property_name']);
    return Inquiry(
      id: id,
      createdAt: createdAt,
      status: InquiryStatus.fromJson(json['status']),
      propertyId: propertyId.isEmpty ? null : propertyId,
      propertyName: propertyName.isEmpty ? null : propertyName,
      phone: _text(json['phone']),
      email: _text(json['email']),
      preferredTime: _text(json['preferred_time']),
      message: _text(json['message']),
    );
  }

  static String _text(Object? value) => value is String ? value.trim() : '';
}

class InquiryPage {
  const InquiryPage({required this.items, required this.hasMore});

  final List<Inquiry> items;
  final bool hasMore;

  factory InquiryPage.fromJson(
    Map<String, dynamic> json, {
    required int page,
    required int pageSize,
  }) {
    final Object? rows = json['items'];
    final List<Map> raw = rows is List
        ? rows.whereType<Map>().toList()
        : const <Map>[];
    final Object? total = json['total'];
    return InquiryPage(
      items: raw
          .map((row) => Inquiry.fromJson(Map<String, dynamic>.from(row)))
          .nonNulls
          .toList(),
      hasMore:
          raw.isNotEmpty &&
          (total is num ? page * pageSize < total : raw.length >= pageSize),
    );
  }
}
