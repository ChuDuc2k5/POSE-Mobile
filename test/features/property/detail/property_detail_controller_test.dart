import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/property/controllers/property_detail_controller.dart';
import 'package:pose_mobile/features/property/controllers/favorites_controller.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';

import '../../../support/test_doubles.dart';

const String propertyId = '11111111-1111-4111-8111-111111111111';

Map<String, dynamic> detailJson() {
  return <String, dynamic>{
    'item': <String, dynamic>{
      'id': propertyId,
      'code': 'TRV-AUR-0212',
      'name': 'Căn hộ  Aurora',
      'location': 'Quận 7',
      'property_type': 'Apartment',
      'area': 73,
      'bedrooms': 2,
      'bathrooms': 2,
      'direction': 'Đông Nam',
      'price': 4850000000,
      'currency': 'VND',
      'availability': 'Available',
      'transaction_type': 'Sale',
      'price_period': 'Total',
      'updated_at': '2026-12-20T00:00:00Z',
    },
    'details': <String, dynamic>{'floor': 12, 'floors': 32},
    'amenities': <dynamic>[],
    'media': <dynamic>[],
    'documents': <dynamic>[],
  };
}

void main() {
  test(
    'loads detail, records one view, and keeps similar failure secondary',
    () async {
      final List<RequestOptions> requests = <RequestOptions>[];
      final Dio dio = Dio()
        ..httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
          requests.add(options);
          if (options.path.endsWith('/properties/$propertyId')) {
            return jsonResponse(detailJson());
          }
          if (options.path.endsWith('/properties/$propertyId/view')) {
            return jsonResponse(<String, dynamic>{});
          }
          if (options.path == '/properties/$propertyId/similar') {
            return jsonResponse(<String, dynamic>{
              'items': <dynamic>[],
            }, statusCode: 500);
          }
          return jsonResponse(<String, dynamic>{});
        });
      final PropertyService service = PropertyService(
        ApiClient(dio, const AppConfig()),
      );
      final PropertyDetailController controller = PropertyDetailController(
        service,
      );
      addTearDown(controller.dispose);

      await controller.load(propertyId);
      expect(controller.status, PropertyDetailStatus.loaded);
      expect(controller.detail?.item.code, 'TRV-AUR-0212');
      expect(controller.similarFailed, isTrue);
      await controller.load(propertyId);

      expect(
        requests
            .where((RequestOptions value) => value.path.endsWith('/view'))
            .length,
        1,
      );
      expect(
        requests
            .where((RequestOptions value) => value.path.endsWith('/similar'))
            .length,
        2,
      );
    },
  );

  test('invalid ids are not requested and 404 becomes not found', () async {
    final List<RequestOptions> requests = <RequestOptions>[];
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
        requests.add(options);
        return jsonResponse(<String, dynamic>{
          'message': 'gone',
        }, statusCode: 404);
      });
    final PropertyService service = PropertyService(
      ApiClient(dio, const AppConfig()),
    );
    final PropertyDetailController controller = PropertyDetailController(
      service,
    );
    addTearDown(controller.dispose);

    await controller.load('not-a-uuid');
    expect(controller.status, PropertyDetailStatus.notFound);
    expect(requests, isEmpty);

    await controller.load(propertyId);
    expect(controller.status, PropertyDetailStatus.notFound);
    expect(requests.single.path, '/mobile/catalog/properties/$propertyId');
  });

  test('loads the main favourite before similar favourites', () async {
    const String similarId = '33333333-3333-4333-8333-333333333333';
    final List<RequestOptions> requests = <RequestOptions>[];
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
        requests.add(options);
        if (options.path == '/mobile/catalog/properties/$propertyId') {
          return jsonResponse(detailJson());
        }
        if (options.path == '/catalog/properties/$propertyId/view') {
          return jsonResponse(<String, dynamic>{});
        }
        if (options.path == '/properties/$propertyId/similar') {
          return jsonResponse(<String, dynamic>{
            'items': <dynamic>[
              <String, dynamic>{'id': similarId, 'name': 'Similar'},
            ],
          });
        }
        if (options.path == '/customer/favorites/status') {
          return jsonResponse(<String, dynamic>{'ids': <String>[]});
        }
        return jsonResponse(<String, dynamic>{});
      });
    final PropertyService service = PropertyService(
      ApiClient(dio, const AppConfig()),
    );
    final FavoritesController favorites = FavoritesController(service);
    final PropertyDetailController controller = PropertyDetailController(
      service,
      favorites,
    );
    addTearDown(controller.dispose);
    addTearDown(favorites.dispose);

    await controller.load(propertyId);

    final List<String> paths = requests
        .map((RequestOptions value) => value.path)
        .toList();
    final List<int> favouriteIndexes = <int>[
      for (int index = 0; index < paths.length; index++)
        if (paths[index] == '/customer/favorites/status') index,
    ];
    expect(favouriteIndexes, hasLength(2));
    expect(paths[favouriteIndexes[0]], '/customer/favorites/status');
    expect(
      paths.indexOf('/properties/$propertyId/similar'),
      greaterThan(favouriteIndexes[0]),
    );
    expect(
      favouriteIndexes[1],
      greaterThan(paths.indexOf('/properties/$propertyId/similar')),
    );
  });
}
