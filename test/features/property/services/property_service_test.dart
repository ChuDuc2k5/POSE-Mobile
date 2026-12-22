import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/property/models/project_summary.dart';
import 'package:pose_mobile/features/property/models/property_filters.dart';
import 'package:pose_mobile/features/property/models/property.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';

import '../../../support/test_doubles.dart';

void main() {
  test(
    'catalogue service uses the mobile endpoints and exact query names',
    () async {
      final List<RequestOptions> requests = <RequestOptions>[];
      final Dio dio = Dio()
        ..httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
          requests.add(options);
          if (options.path.endsWith('/home')) {
            return jsonResponse(<String, dynamic>{
              'total': 1,
              'types': <dynamic>[],
              'projects': <dynamic>[],
              'latest': <dynamic>[],
              'rent': <dynamic>[],
            });
          }
          if (options.path.endsWith('/suggest')) {
            return jsonResponse(<String, dynamic>{
              'projects': <dynamic>[],
              'areas': <dynamic>[],
              'properties': <dynamic>[],
            });
          }
          return jsonResponse(<String, dynamic>{
            'items': <dynamic>[],
            'total': 0,
            'page': 1,
            'pageSize': 12,
          });
        });
      final PropertyService service = PropertyService(
        ApiClient(dio, const AppConfig()),
      );
      await service.home();
      await service.suggest('can ho');
      await service.search(
        PropertyFilters(
          types: <PropertyType>{PropertyType.apartment},
          project: const ProjectSummary(id: 'green-hill', name: 'Green Hill'),
        ),
      );
      expect(requests.map((RequestOptions value) => value.path), <String>[
        '/mobile/catalog/home',
        '/mobile/catalog/suggest',
        '/mobile/catalog/search',
      ]);
      expect(requests[2].queryParameters, <String, dynamic>{
        'project': 'green-hill',
        'types': 'Apartment',
        'page': '1',
        'pageSize': '12',
      });
    },
  );
}
