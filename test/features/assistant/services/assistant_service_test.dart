import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';

import '../../../support/test_doubles.dart';

void main() {
  test('sessions requests page one', () async {
    final List<RequestOptions> requests = <RequestOptions>[];
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
        requests.add(options);
        return jsonResponse(<String, dynamic>{'items': <dynamic>[]});
      });
    final AssistantService service = AssistantService(
      ApiClient(dio, const AppConfig()),
    );
    expect(await service.sessions(), isEmpty);
    expect(requests.single.queryParameters['page'], '1');
  });

  test('session requests the selected id', () async {
    final List<RequestOptions> requests = <RequestOptions>[];
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
        requests.add(options);
        return jsonResponse(<String, dynamic>{'session': <String, dynamic>{}});
      });
    final AssistantService service = AssistantService(
      ApiClient(dio, const AppConfig()),
    );
    await service.session('abc');
    expect(requests.single.path, contains('/ai/sessions/abc'));
  });

  test('deleteSession uses DELETE', () async {
    final List<RequestOptions> requests = <RequestOptions>[];
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
        requests.add(options);
        return jsonResponse(<String, dynamic>{});
      });
    final AssistantService service = AssistantService(
      ApiClient(dio, const AppConfig()),
    );
    await service.deleteSession('abc');
    expect(requests.single.method, 'DELETE');
  });

  test('action endpoints encode confirm and cancel', () async {
    final List<RequestOptions> requests = <RequestOptions>[];
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
        requests.add(options);
        return jsonResponse(<String, dynamic>{});
      });
    final AssistantService service = AssistantService(
      ApiClient(dio, const AppConfig()),
    );
    await service.action('a1', confirm: true);
    await service.action('a1', confirm: false);
    expect(
      requests.map((item) => item.path),
      contains('/ai/actions/a1/confirm'),
    );
    expect(
      requests.map((item) => item.path),
      contains('/ai/actions/a1/cancel'),
    );
  });

  test('handoff forwards the session body and response', () async {
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
        expect(options.data['session_id'], 's1');
        return jsonResponse(<String, dynamic>{'message': 'received'});
      });
    final AssistantService service = AssistantService(
      ApiClient(dio, const AppConfig()),
    );
    final Map<String, dynamic> result = await service.handoff(<String, dynamic>{
      'session_id': 's1',
    });
    expect(result['message'], 'received');
  });
}
