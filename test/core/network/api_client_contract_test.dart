import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';

import '../../support/test_doubles.dart';

void main() {
  test('PUT and DELETE without a body send no body', () async {
    final List<RequestOptions> requests = <RequestOptions>[];
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
        requests.add(options);
        return jsonResponse(<String, String>{'ok': 'yes'});
      });
    final ApiClient client = ApiClient(dio, const AppConfig());
    await client.put('/customer/favorites/1');
    await client.delete('/customer/favorites/1');
    expect(requests.map((RequestOptions value) => value.method), <String>[
      'PUT',
      'DELETE',
    ]);
    expect(
      requests.every((RequestOptions value) => value.data == null),
      isTrue,
    );
  });
}
