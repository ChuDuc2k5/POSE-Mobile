enum NotificationKind { appointment, lead, inquiry, property, system, message }

NotificationKind notificationKindFromValue(Object? value) {
  return NotificationKind.values.firstWhere(
    (NotificationKind kind) => kind.name == value,
    orElse: () => NotificationKind.system,
  );
}

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.data,
    required this.readAt,
    required this.createdAt,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get unread => readAt == null;

  static NotificationItem? fromJson(Object? value) {
    if (value is! Map) return null;
    late final Map<String, dynamic> json;
    try {
      json = Map<String, dynamic>.from(value);
    } catch (_) {
      return null;
    }
    final Object? id = json['id'];
    final Object? kind = json['kind'];
    final Object? title = json['title'];
    final Object? body = json['body'];
    final Object? data = json['data'];
    final Object? createdAt = json['created_at'];
    if (!json.containsKey('read_at') ||
        id is! String ||
        id.isEmpty ||
        kind is! String ||
        kind.isEmpty ||
        title is! String ||
        body is! String ||
        data is! Map ||
        createdAt is! String ||
        createdAt.isEmpty) {
      return null;
    }

    DateTime parsedCreatedAt;
    try {
      parsedCreatedAt = DateTime.parse(createdAt);
    } on FormatException {
      return null;
    }

    DateTime? parsedReadAt;
    final Object? readAt = json['read_at'];
    if (readAt != null) {
      if (readAt is! String || readAt.isEmpty) return null;
      try {
        parsedReadAt = DateTime.parse(readAt);
      } on FormatException {
        return null;
      }
    }

    late final Map<String, dynamic> parsedData;
    try {
      parsedData = Map<String, dynamic>.from(data);
    } catch (_) {
      return null;
    }
    return NotificationItem(
      id: id,
      kind: notificationKindFromValue(kind),
      title: title,
      body: body,
      data: parsedData,
      readAt: parsedReadAt,
      createdAt: parsedCreatedAt,
    );
  }

  NotificationItem copyWith({DateTime? readAt}) {
    return NotificationItem(
      id: id,
      kind: kind,
      title: title,
      body: body,
      data: data,
      readAt: readAt,
      createdAt: createdAt,
    );
  }
}

class NotificationPage {
  const NotificationPage({
    required this.items,
    required this.nextCursor,
    required this.unreadCount,
  });

  final List<NotificationItem> items;
  final String? nextCursor;
  final int unreadCount;

  factory NotificationPage.fromJson(Map<String, dynamic> json) {
    final Object? rawItems = json['items'];
    final List<NotificationItem> items = rawItems is List
        ? rawItems
              .map(NotificationItem.fromJson)
              .whereType<NotificationItem>()
              .toList()
        : <NotificationItem>[];
    final Object? cursor = json['nextCursor'];
    return NotificationPage(
      items: items,
      nextCursor: cursor is String && cursor.isNotEmpty ? cursor : null,
      unreadCount: json['unreadCount'] is int ? json['unreadCount'] as int : 0,
    );
  }
}
