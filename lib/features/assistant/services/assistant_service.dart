import '../../../core/network/api_client.dart';

import 'package:dio/dio.dart';

class AssistantService {
  const AssistantService(this.client);
  final ApiClient client;

  Future<ApiStream> chat(
    Map<String, dynamic> body, {
    required CancelToken cancelToken,
  }) {
    return client.postStream(
      '/ai/chat/stream',
      body: body,
      cancelToken: cancelToken,
    );
  }

  Future<List<Map<String, dynamic>>> sessions({
    CancelToken? cancelToken,
  }) async {
    final Map<String, dynamic> result = await client.get(
      '/ai/sessions',
      query: <String, String>{'page': '1'},
      cancelToken: cancelToken,
    );
    final dynamic items = result['items'];
    return items is List
        ? items
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList(growable: false)
        : const <Map<String, dynamic>>[];
  }

  Future<Map<String, dynamic>> session(String id) {
    return client.get('/ai/sessions/$id');
  }

  Future<Map<String, dynamic>> deleteSession(String id) {
    return client.delete('/ai/sessions/$id');
  }

  Future<Map<String, dynamic>> action(String id, {required bool confirm}) {
    return client.post(
      '/ai/actions/$id/${confirm ? 'confirm' : 'cancel'}',
      body: <String, dynamic>{},
    );
  }

  Future<Map<String, dynamic>> handoff(
    Map<String, dynamic> body, {
    CancelToken? cancelToken,
  }) {
    return client.post('/ai/handoff', body: body, cancelToken: cancelToken);
  }
}
