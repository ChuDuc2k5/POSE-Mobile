import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/assistant/controllers/history_controller.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';

import '../../../support/test_doubles.dart';

void main() {
  test('history loads server items and groups them', () async {
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter(
        (RequestOptions options) async => jsonResponse(<String, dynamic>{
          'items': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 's1',
              'title': 'Tìm nhà',
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            },
          ],
        }),
      );
    final HistoryController controller = HistoryController(
      AssistantService(ApiClient(dio, const AppConfig())),
      MemorySecureStore(),
      userId: () => 'user-1',
    );
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.items, hasLength(1));
    expect(controller.groups(), isNotEmpty);
  });

  test('history sorts newest sessions first', () async {
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter(
        (RequestOptions options) async => jsonResponse(<String, dynamic>{
          'items': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'old',
              'updated_at': '2026-12-20T00:00:00Z',
            },
            <String, dynamic>{
              'id': 'new',
              'updated_at': '2026-12-24T00:00:00Z',
            },
          ],
        }),
      );
    final HistoryController controller = HistoryController(
      AssistantService(ApiClient(dio, const AppConfig())),
      MemorySecureStore(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.items.map((item) => item.id), <String>['new', 'old']);
  });

  test('pinning persists under the user key', () async {
    final MemorySecureStore store = MemorySecureStore();
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter(
        (RequestOptions options) async => jsonResponse(<String, dynamic>{
          'items': <Map<String, dynamic>>[
            <String, dynamic>{'id': 's1', 'updated_at': '2026-12-24T00:00:00Z'},
          ],
        }),
      );
    final HistoryController controller = HistoryController(
      AssistantService(ApiClient(dio, const AppConfig())),
      store,
      userId: () => 'pin-user',
    );
    addTearDown(controller.dispose);
    await controller.load();
    await controller.togglePin('s1');
    expect(controller.items.single.pinned, isTrue);
    expect(await store.read(controller.pinsKey), contains('s1'));
  });

  test('toggling a pin twice unpins the row', () async {
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter(
        (RequestOptions options) async => jsonResponse(<String, dynamic>{
          'items': <Map<String, dynamic>>[
            <String, dynamic>{'id': 's1', 'updated_at': '2026-12-24T00:00:00Z'},
          ],
        }),
      );
    final HistoryController controller = HistoryController(
      AssistantService(ApiClient(dio, const AppConfig())),
      MemorySecureStore(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    await controller.togglePin('s1');
    await controller.togglePin('s1');
    expect(controller.items.single.pinned, isFalse);
  });

  test('successful delete removes a session', () async {
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter(
        (RequestOptions options) async => jsonResponse(<String, dynamic>{
          'items': <Map<String, dynamic>>[
            <String, dynamic>{'id': 's1', 'updated_at': '2026-12-24T00:00:00Z'},
          ],
        }),
      );
    final HistoryController controller = HistoryController(
      AssistantService(ApiClient(dio, const AppConfig())),
      MemorySecureStore(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    expect(await controller.delete('s1'), isNull);
    expect(controller.items, isEmpty);
  });

  test('failed delete rolls back the session', () async {
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
        if (options.method == 'DELETE') {
          return jsonResponse(<String, dynamic>{
            'message': 'no',
          }, statusCode: 500);
        }
        return jsonResponse(<String, dynamic>{
          'items': <Map<String, dynamic>>[
            <String, dynamic>{'id': 's1', 'updated_at': '2026-12-24T00:00:00Z'},
          ],
        });
      });
    final HistoryController controller = HistoryController(
      AssistantService(ApiClient(dio, const AppConfig())),
      MemorySecureStore(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    expect(await controller.delete('s1'), isNotNull);
    expect(controller.items, hasLength(1));
  });

  test('clear prevents a late load from restoring rows', () async {
    final Completer<ResponseBody> pending = Completer<ResponseBody>();
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter(
        (RequestOptions options) async => pending.future,
      );
    final HistoryController controller = HistoryController(
      AssistantService(ApiClient(dio, const AppConfig())),
      MemorySecureStore(),
    );
    addTearDown(controller.dispose);
    final Future<void> loading = controller.load();
    controller.clear();
    pending.complete(
      jsonResponse(<String, dynamic>{
        'items': <Map<String, dynamic>>[
          <String, dynamic>{'id': 'late', 'updated_at': '2026-12-24T00:00:00Z'},
        ],
      }),
    );
    await loading;
    expect(controller.items, isEmpty);
  });

  test('date groups include pinned rows first', () async {
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter(
        (RequestOptions options) async => jsonResponse(<String, dynamic>{
          'items': <Map<String, dynamic>>[
            <String, dynamic>{'id': 's1', 'updated_at': '2026-12-24T00:00:00Z'},
          ],
        }),
      );
    final MemorySecureStore store = MemorySecureStore();
    final HistoryController controller = HistoryController(
      AssistantService(ApiClient(dio, const AppConfig())),
      store,
      now: () => DateTime.utc(2026, 12, 24, 3),
    );
    addTearDown(controller.dispose);
    await controller.load();
    await controller.togglePin('s1');
    expect(controller.groups().first.items.single.id, 's1');
  });
}
