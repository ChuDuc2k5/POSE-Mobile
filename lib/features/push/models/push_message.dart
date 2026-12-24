class PushMessage {
  const PushMessage({
    required this.title,
    required this.body,
    required this.data,
    this.id,
  });

  final String title;
  final String body;
  final Map<String, dynamic> data;
  final String? id;

  String? get notificationId {
    final Object? explicit = data['notificationId'];
    if (explicit is String && explicit.isNotEmpty) return explicit;
    return id;
  }
}
