import 'package:flutter/foundation.dart';

@immutable
class ConversationItem {
  const ConversationItem({
    required this.id,
    required this.name,
    this.role = 'Chuyên viên',
    this.propertyId,
    this.propertyName,
    this.preview = '',
    this.createdAt,
    this.mine = false,
    this.unreadCount = 0,
  });
  final String id, name, role, preview;
  final String? propertyId, propertyName;
  final DateTime? createdAt;
  final bool mine;
  final int unreadCount;
  factory ConversationItem.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> counterpart = _map(json['counterpart']);
    final Map<String, dynamic> property = _map(json['property']);
    final Map<String, dynamic> last = _map(json['lastMessage']);
    return ConversationItem(
      id: json['id'] as String? ?? '',
      name: counterpart['name'] as String? ?? '',
      role: counterpart['role'] as String? ?? 'Chuyên viên',
      propertyId: property['id'] as String?,
      propertyName: property['name'] as String?,
      preview: last['preview'] as String? ?? '',
      createdAt: _date(last['createdAt']),
      mine: last['mine'] == true,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
    );
  }
  ConversationItem copyWith({
    String? preview,
    DateTime? createdAt,
    bool? mine,
    int? unreadCount,
  }) => ConversationItem(
    id: id,
    name: name,
    role: role,
    propertyId: propertyId,
    propertyName: propertyName,
    preview: preview ?? this.preview,
    createdAt: createdAt ?? this.createdAt,
    mine: mine ?? this.mine,
    unreadCount: unreadCount ?? this.unreadCount,
  );
}

enum MessageKind { text, image, property, appointment }

enum MessageDelivery { sending, sent, failed }

@immutable
class ConversationMessage {
  const ConversationMessage({
    required this.id,
    required this.kind,
    required this.body,
    required this.createdAt,
    required this.mine,
    this.propertyId,
    this.appointmentId,
    this.url,
    this.clientId,
    this.localBytes,
    this.delivery = MessageDelivery.sent,
  });
  final String id, body;
  final MessageKind kind;
  final DateTime createdAt;
  final bool mine;
  final String? propertyId, appointmentId, url, clientId;
  final Uint8List? localBytes;
  final MessageDelivery delivery;
  factory ConversationMessage.fromJson(Map<String, dynamic> json) =>
      ConversationMessage(
        id: json['id'] as String? ?? '',
        kind: MessageKind.values.firstWhere(
          (MessageKind value) => value.name == json['kind'],
          orElse: () => MessageKind.text,
        ),
        body: json['body'] as String? ?? '',
        propertyId: json['propertyId'] as String?,
        appointmentId: json['appointmentId'] as String?,
        createdAt:
            _date(json['createdAt']) ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        mine: json['mine'] == true,
        url: json['url'] as String?,
        clientId: json['clientId'] as String?,
      );
  ConversationMessage copyWith({
    String? id,
    String? url,
    MessageDelivery? delivery,
    Uint8List? localBytes,
  }) => ConversationMessage(
    id: id ?? this.id,
    kind: kind,
    body: body,
    propertyId: propertyId,
    appointmentId: appointmentId,
    createdAt: createdAt,
    mine: mine,
    url: url ?? this.url,
    clientId: clientId,
    localBytes: localBytes ?? this.localBytes,
    delivery: delivery ?? this.delivery,
  );
}

@immutable
class ConversationPage {
  const ConversationPage(this.items, this.nextCursor);
  final List<ConversationItem> items;
  final String? nextCursor;
  factory ConversationPage.fromJson(Map<String, dynamic> json) =>
      ConversationPage(
        (json['items'] as List? ?? const <dynamic>[])
            .whereType<Map>()
            .map(
              (Map row) =>
                  ConversationItem.fromJson(Map<String, dynamic>.from(row)),
            )
            .toList(),
        json['nextCursor'] as String?,
      );
}

@immutable
class MessagePage {
  const MessagePage(this.items, this.nextCursor);
  final List<ConversationMessage> items;
  final String? nextCursor;
  factory MessagePage.fromJson(Map<String, dynamic> json) => MessagePage(
    (json['items'] as List? ?? const <dynamic>[])
        .whereType<Map>()
        .map(
          (Map row) =>
              ConversationMessage.fromJson(Map<String, dynamic>.from(row)),
        )
        .toList(),
    json['nextCursor'] as String?,
  );
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toUtc() : null;
