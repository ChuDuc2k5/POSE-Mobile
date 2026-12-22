import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/property/controllers/favorites_controller.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';

import '../../../support/test_doubles.dart';

PropertyService serviceFor(
  Future<ResponseBody> Function(RequestOptions) handler,
) {
  final Dio dio = Dio()..httpClientAdapter = FakeHttpAdapter(handler);
  return PropertyService(ApiClient(dio, const AppConfig()));
}

void main() {
  test(
    'load batches status requests, failed loads stay unknown, and clear resets',
    () async {
      final List<RequestOptions> requests = <RequestOptions>[];
      final FavoritesController controller = FavoritesController(
        serviceFor((RequestOptions options) async {
          requests.add(options);
          return jsonResponse(<String, dynamic>{
            'ids': <String>['1'],
          });
        }),
      );
      addTearDown(controller.dispose);
      await controller.load(List<String>.generate(51, (int index) => '$index'));
      expect(requests, hasLength(2));
      expect(requests.first.queryParameters['ids'], contains('0'));
      expect(controller.isSaved('1'), isTrue);
      controller.clear();
      expect(controller.isSaved('1'), isFalse);
    },
  );

  test('failed load is retried instead of marking ids known', () async {
    int calls = 0;
    final FavoritesController controller = FavoritesController(
      serviceFor((RequestOptions options) async {
        calls++;
        if (calls == 1) {
          return jsonResponse(<String, String>{
            'message': 'down',
          }, statusCode: 503);
        }
        return jsonResponse(<String, dynamic>{'ids': <String>[]});
      }),
    );
    addTearDown(controller.dispose);
    await controller.load(<String>['1']);
    await controller.load(<String>['1']);
    expect(calls, 2);
  });

  test('optimistic toggle rolls back, ignores a second tap, and preserves a late load', () async {
    final Completer<ResponseBody> status = Completer<ResponseBody>();
    int saves = 0;
    final FavoritesController controller = FavoritesController(
      serviceFor((RequestOptions options) async {
        if (options.path == '/customer/favorites/status') return status.future;
        saves++;
        return jsonResponse(<String, String>{'message': 'ok'});
      }),
    );
    addTearDown(controller.dispose);
    final Future<void> load = controller.load(<String>['1']);
    final Future<String?> toggle = controller.toggle('1');
    expect(controller.isSaved('1'), isTrue);
    expect(controller.toggle('1'), completion(isNull));
    status.complete(jsonResponse(<String, dynamic>{'ids': <String>[]}));
    await load;
    expect(await toggle, isNull);
    expect(controller.isSaved('1'), isTrue);
    expect(saves, 1);
  });

  test(
    'failed save returns the server message and restores prior state',
    () async {
      final FavoritesController controller = FavoritesController(
        serviceFor((RequestOptions options) async {
          return jsonResponse(<String, String>{
            'message': 'Không lưu được.',
          }, statusCode: 500);
        }),
      );
      addTearDown(controller.dispose);
      final String? error = await controller.toggle('1');
      expect(error, 'Không lưu được.');
      expect(controller.isSaved('1'), isFalse);
    },
  );
}
