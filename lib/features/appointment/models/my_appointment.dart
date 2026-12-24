enum AppointmentStatus {
  scheduled,
  confirmed,
  completed,
  cancelled,
  unknown;

  static AppointmentStatus parse(Object? value) {
    return switch (value) {
      'SCHEDULED' => AppointmentStatus.scheduled,
      'CONFIRMED' => AppointmentStatus.confirmed,
      'COMPLETED' => AppointmentStatus.completed,
      'CANCELLED' => AppointmentStatus.cancelled,
      _ => AppointmentStatus.unknown,
    };
  }

  String get label {
    return switch (this) {
      AppointmentStatus.scheduled => 'Chờ xác nhận',
      AppointmentStatus.confirmed => 'Đã xác nhận',
      AppointmentStatus.completed => 'Đã hoàn thành',
      AppointmentStatus.cancelled => 'Đã huỷ',
      AppointmentStatus.unknown => 'Đang cập nhật',
    };
  }
}

/// What the customer said about a finished viewing.
class AppointmentReview {
  const AppointmentReview({required this.rating, this.comment = ''});

  final int rating;
  final String comment;

  static AppointmentReview? fromJson(Object? json) {
    if (json is! Map) return null;
    final Object? rating = json['rating'];
    if (rating is! int || rating < 1 || rating > 5) return null;
    final Object? comment = json['comment'];
    return AppointmentReview(
      rating: rating,
      comment: comment is String ? comment.trim() : '',
    );
  }
}

/// A viewing the signed-in customer booked.
class MyAppointment {
  const MyAppointment({
    required this.id,
    required this.startsAt,
    required this.status,
    this.endsAt,
    this.advisorName,
    this.advisorPhone,
    this.propertyId,
    this.propertyName,
    this.thumbnailId,
    this.notes,
    this.cancelReason,
    this.review,
  });

  final String id;

  /// Always in UTC; views show it in Vietnam time.
  final DateTime startsAt;
  final DateTime? endsAt;
  final AppointmentStatus status;
  final String? advisorName;

  /// Only sent while the visit is still open.
  final String? advisorPhone;
  final String? propertyId;
  final String? propertyName;
  final String? thumbnailId;
  final String? notes;
  final String? cancelReason;
  final AppointmentReview? review;

  bool canCancel(DateTime now) {
    return startsAt.isAfter(now) &&
        (status == AppointmentStatus.scheduled ||
            status == AppointmentStatus.confirmed);
  }

  /// Null when the row has no usable id or time.
  static MyAppointment? fromJson(Map<String, dynamic> json) {
    final String? id = _text(json['id']);
    final DateTime? startsAt = _date(json['starts_at']);
    if (id == null || startsAt == null) return null;
    final Object? property = json['property'];
    final Map<Object?, Object?> home = property is Map
        ? property
        : const <Object?, Object?>{};
    return MyAppointment(
      id: id,
      startsAt: startsAt,
      endsAt: _date(json['ends_at']),
      status: AppointmentStatus.parse(json['status']),
      advisorName: _text(json['sales_name']),
      advisorPhone: _text(json['sales_phone']),
      propertyId: _text(home['id']),
      propertyName: _text(home['name']),
      thumbnailId: _text(home['thumbnail_id']),
      notes: _text(json['notes']),
      cancelReason: _text(json['cancel_reason']),
      review: AppointmentReview.fromJson(json['review']),
    );
  }

  static String? _text(Object? value) {
    return value is String && value.trim().isNotEmpty ? value.trim() : null;
  }

  static DateTime? _date(Object? value) {
    return value is String ? DateTime.tryParse(value)?.toUtc() : null;
  }
}

class MyAppointmentPage {
  const MyAppointmentPage({required this.items, required this.hasMore});

  final List<MyAppointment> items;
  final bool hasMore;

  factory MyAppointmentPage.fromJson(Map<String, dynamic> json) {
    final Object? rows = json['items'];
    final List<Object?> values = rows is List ? rows : const <Object?>[];
    final Object? size = json['pageSize'];
    return MyAppointmentPage(
      items: values
          .whereType<Map>()
          .map(
            (Map row) => MyAppointment.fromJson(Map<String, dynamic>.from(row)),
          )
          .nonNulls
          .toList(growable: false),
      hasMore: values.length >= (size is int && size > 0 ? size : 50),
    );
  }
}
