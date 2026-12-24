import 'dart:typed_data';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/message_models.dart';

class MessagesService {
  MessagesService(this.client, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;
  final ApiClient client;
  final DateTime Function() _clock;
  DateTime? _imageWindowStart;
  int _imageCallCount = 0;
  void clearImageBudget() {
    _imageWindowStart = null;
    _imageCallCount = 0;
  }

  Future<int> unreadCount() async {
    final Map<String, dynamic> result = await client.get(
      '/conversations/unread-count',
    );
    return (result['total'] as num?)?.toInt() ?? 0;
  }

  Future<Map<String, dynamic>> favorites({int page = 1}) async {
    return client.get(
      '/customer/favorites',
      query: <String, String>{'page': '$page', 'pageSize': '50'},
    );
  }

  Future<ConversationPage> conversations({String? cursor}) async {
    final Map<String, String> query = <String, String>{'limit': '20'};
    if (cursor != null) query['cursor'] = cursor;
    return ConversationPage.fromJson(
      await client.get('/conversations', query: query),
    );
  }

  Future<ConversationItem> create({String? propertyId}) async {
    final Map<String, dynamic> body = <String, dynamic>{};
    if (propertyId != null) body['propertyId'] = propertyId;
    return ConversationItem.fromJson(
      await client.post('/conversations', body: body),
    );
  }

  Future<MessagePage> messages(String id, {String? before}) async {
    final Map<String, String> query = <String, String>{'limit': '30'};
    if (before != null) query['before'] = before;
    return MessagePage.fromJson(
      await client.get('/conversations/$id/messages', query: query),
    );
  }

  Future<ConversationMessage> sendText(
    String id,
    String clientId,
    String body,
  ) async => ConversationMessage.fromJson(
    await client.post(
      '/conversations/$id/messages',
      body: <String, dynamic>{
        'clientId': clientId,
        'kind': 'text',
        'body': body,
      },
    ),
  );
  Future<ConversationMessage> sendProperty(
    String id,
    String clientId,
    String propertyId,
  ) async => ConversationMessage.fromJson(
    await client.post(
      '/conversations/$id/messages',
      body: <String, dynamic>{
        'clientId': clientId,
        'kind': 'property',
        'propertyId': propertyId,
      },
    ),
  );
  Future<ConversationMessage> sendImage(
    String id,
    String clientId,
    Uint8List bytes,
    String filename,
  ) async {
    if (bytes.length > 5 * 1024 * 1024) {
      throw const ApiException(
        kind: ApiFailureKind.validation,
        message: 'Ảnh tối đa 5 MB.',
        status: 413,
        code: 'TOO_LARGE',
      );
    }
    final DateTime now = _clock().toUtc();
    if (_imageWindowStart == null ||
        now.isBefore(_imageWindowStart!) ||
        now.difference(_imageWindowStart!) >= const Duration(minutes: 15)) {
      _imageWindowStart = now;
      _imageCallCount = 0;
    }
    if (_imageCallCount >= 10) {
      throw const ApiException(
        kind: ApiFailureKind.rateLimited,
        message: 'Bạn đã gửi quá nhiều ảnh. Vui lòng thử lại sau.',
        status: 429,
        code: 'RATE_LIMIT',
      );
    }
    _imageCallCount++;
    final String type = filename.toLowerCase().endsWith('.png')
        ? 'image/png'
        : filename.toLowerCase().endsWith('.webp')
        ? 'image/webp'
        : 'image/jpeg';
    final Map<String, dynamic> result = await client.upload(
      '/conversations/$id/images',
      fields: <String, String>{'clientId': clientId},
      fileField: 'file',
      bytes: bytes,
      filename: filename,
      contentType: type,
    );
    return ConversationMessage.fromJson(result);
  }

  Future<void> markRead(String id) async {
    await client.post('/conversations/$id/read');
  }
}
