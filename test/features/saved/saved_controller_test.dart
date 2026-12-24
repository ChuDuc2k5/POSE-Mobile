import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/property/controllers/favorites_controller.dart';
import 'package:pose_mobile/features/property/models/property.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';
import 'package:pose_mobile/features/saved/controllers/saved_controller.dart';
import 'package:pose_mobile/features/saved/models/saved_property.dart';

import '../../support/test_doubles.dart';

Map<String, dynamic> savedRow(
  String id, {
  Object? price = 1000000000,
  String type = 'Apartment',
  bool listed = true,
}) => <String, dynamic>{
  'property_id': id,
  'created_at': '2026-12-20T02:00:00Z',
  'property': listed
      ? <String, dynamic>{
          'id': id,
          'name': 'Căn $id',
          'price': price,
          'property_type': type,
          'transaction_type': 'Sale',
          'availability': 'Available',
        }
      : null,
};

void main() {
  late FakeHttpAdapter adapter;
  late FavoritesController favorites;
  late SavedController controller;

  void start(Future<ResponseBody> Function(RequestOptions) handler) {
    adapter = FakeHttpAdapter(handler);
    final PropertyService service = PropertyService(
      ApiClient(Dio()..httpClientAdapter = adapter, const AppConfig()),
    );
    favorites = FavoritesController(service);
    controller = SavedController(service, favorites);
    addTearDown(() {
      controller.dispose();
      favorites.dispose();
    });
  }

  List<String> ids() => controller.visible.map((row) => row.id).toList();

  Map<String, dynamic> page(List<Map<String, dynamic>> rows, int total) =>
      <String, dynamic>{'items': rows, 'total': total};

  test('loads every page and keeps the server order', () async {
    start((request) async {
      expect(request.path, '/customer/favorites');
      expect(request.queryParameters['pageSize'], '50');
      final int number = int.parse(request.queryParameters['page'] as String);
      return jsonResponse(
        page(<Map<String, dynamic>>[
          for (int i = (number - 1) * 50; i < number * 50 && i < 70; i++)
            savedRow('p$i'),
        ], 70),
      );
    });
    await controller.load();
    expect(adapter.requests, hasLength(2));
    expect(ids(), List<String>.generate(70, (index) => 'p$index'));
    expect(controller.loadingRest, isFalse);
    expect(favorites.isSaved('p69'), isTrue);
  });

  test('type filter and price order cover the list, unpriced last', () async {
    start(
      (_) async => jsonResponse(
        page(<Map<String, dynamic>>[
          savedRow('a', price: 5),
          savedRow('gone', listed: false),
          savedRow('b', price: 2, type: 'Villa'),
          savedRow('c', price: null),
          savedRow('d', price: 9),
        ], 5),
      ),
    );
    await controller.load();
    expect(controller.types, <PropertyType>[
      PropertyType.apartment,
      PropertyType.villa,
    ]);
    controller.selectSort(SavedSort.priceAscending);
    expect(ids(), <String>['b', 'a', 'd', 'gone', 'c']);
    controller.selectSort(SavedSort.priceDescending);
    expect(ids(), <String>['d', 'a', 'b', 'gone', 'c']);
    controller.selectType(PropertyType.apartment);
    expect(ids(), <String>['d', 'a', 'c']);
    controller.selectType(PropertyType.apartment);
    expect(controller.type, isNull);
  });

  test('a failed removal puts the home back in its place', () async {
    start((request) async {
      if (request.method == 'DELETE') {
        return jsonResponse(<String, String>{
          'message': 'Máy chủ bận.',
        }, statusCode: 500);
      }
      return jsonResponse(
        page(<Map<String, dynamic>>[
          savedRow('a'),
          savedRow('b'),
          savedRow('c'),
        ], 3),
      );
    });
    await controller.load();
    final Future<String?> removal = favorites.toggle('b');
    expect(ids(), <String>['a', 'c']);
    expect(await removal, 'Máy chủ bận.');
    expect(ids(), <String>['a', 'b', 'c']);
  });

  test('a list requested before a removal does not bring it back', () async {
    final Completer<ResponseBody> late = Completer<ResponseBody>();
    int lists = 0;
    start((request) async {
      if (request.method == 'DELETE') {
        return jsonResponse(<String, dynamic>{'saved': false});
      }
      final ResponseBody body = jsonResponse(
        page(<Map<String, dynamic>>[savedRow('a'), savedRow('b')], 2),
      );
      return ++lists == 1 ? body : late.future;
    });
    await controller.load();
    final Future<void> refresh = controller.load(silent: true);
    await pumpEventQueue();
    await favorites.toggle('a');
    late.complete(
      jsonResponse(
        page(<Map<String, dynamic>>[savedRow('a'), savedRow('b')], 2),
      ),
    );
    await refresh;
    expect(ids(), <String>['b']);
  });

  test('failure keeps loaded homes; a silent one stays quiet', () async {
    bool fail = false;
    start((_) async {
      if (fail) {
        return jsonResponse(<String, String>{
          'message': 'Máy chủ bận.',
        }, statusCode: 500);
      }
      return jsonResponse(page(<Map<String, dynamic>>[savedRow('a')], 1));
    });
    await controller.load();
    fail = true;
    await controller.load(silent: true);
    expect(controller.error, isNull);
    await controller.load();
    expect(controller.error, 'Máy chủ bận.');
    expect(ids(), <String>['a']);
    expect(controller.loading, isFalse);
  });

  test('malformed rows are skipped', () {
    final SavedPropertyPage result = SavedPropertyPage.fromJson(
      <String, dynamic>{
        'items': <Object?>[
          null,
          <String, dynamic>{'property_id': 4},
          savedRow('ok'),
        ],
      },
      page: 1,
      pageSize: 50,
    );
    expect(result.items.single.id, 'ok');
    expect(result.hasMore, isFalse);
  });
}
