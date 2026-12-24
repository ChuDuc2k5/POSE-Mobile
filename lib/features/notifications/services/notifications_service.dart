import '../../../core/network/api_client.dart';
import '../../../core/network/wake_up_retry.dart';
import '../models/notification.dart';

class NotificationsService {
  const NotificationsService(this.client);

  final ApiClient client;

  Future<NotificationPage> page({
    NotificationKind? kind,
    String? cursor,
    bool wakeUp = false,
  }) async {
    final Map<String, String> query = <String, String>{
      ...?kind == null ? null : <String, String>{'kind': kind.name},
      ...?cursor == null ? null : <String, String>{'cursor': cursor},
      'limit': '20',
    };
    Future<Map<String, dynamic>> request() =>
        client.get('/notifications', query: query);
    final Map<String, dynamic> response = wakeUp
        ? await withWakeUp(request)
        : await request();
    return NotificationPage.fromJson(response);
  }

  Future<void> markRead(String id) async {
    await client.post('/notifications/$id/read');
  }

  Future<void> markAllRead() async {
    await client.post('/notifications/read-all');
  }

  Future<void> deleteNotification(String id) async {
    await client.delete('/notifications/$id');
  }

  Future<int> unreadMessageCount() async {
    final Map<String, dynamic> response = await client.get(
      '/conversations/unread-count',
    );
    return response['total'] is int ? response['total'] as int : 0;
  }
}
