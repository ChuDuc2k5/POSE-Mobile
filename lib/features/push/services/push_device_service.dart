import '../../../core/network/api_client.dart';

class PushDeviceService {
  const PushDeviceService(this.client);

  final ApiClient client;

  Future<void> register({
    required String token,
    required String platform,
  }) async {
    await client.post(
      '/notifications/devices',
      body: <String, dynamic>{'token': token, 'platform': platform},
    );
  }

  Future<void> remove({required String token}) async {
    await client.delete(
      '/notifications/devices',
      body: <String, dynamic>{'token': token},
    );
  }
}
