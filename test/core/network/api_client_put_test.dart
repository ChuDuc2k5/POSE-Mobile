import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';

import '../../support/test_doubles.dart';

void main() {
  test('PUT preserves a body when supplied and null when omitted', () async {
    final List<RequestOptions> requests = <RequestOptions>[];
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        requests.add(options);
        return jsonResponse(<String, String>{'ok': 'yes'});
      });
    final ApiClient client = ApiClient(dio, const AppConfig());

    await client.put('/one', body: <String, dynamic>{'name': 'A'});
    await client.put('/two');

    expect(requests[0].method, 'PUT');
    expect(requests[0].data, <String, dynamic>{'name': 'A'});
    expect(requests[1].method, 'PUT');
    expect(requests[1].data, isNull);
  });
}
