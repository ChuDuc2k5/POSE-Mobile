/// Where a notification leads, from its `data` object (`screen` and `id`).
class NotificationTarget {
  const NotificationTarget({required this.screen, required this.id});

  final String screen;
  final String id;

  static NotificationTarget? fromData(Map<String, dynamic>? data) {
    final Object? screen = data?['screen'];
    final Object? id = data?['id'];
    if (screen is! String || screen.isEmpty || id is! String || id.isEmpty) {
      return null;
    }
    return NotificationTarget(screen: screen, id: id);
  }
}
