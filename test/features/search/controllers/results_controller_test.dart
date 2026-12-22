import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/features/property/models/property.dart';
import 'package:pose_mobile/features/property/models/property_filters.dart';
import 'package:pose_mobile/features/property/models/property_page.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';
import 'package:pose_mobile/features/search/controllers/results_controller.dart';

class _MockPropertyService extends Mock implements PropertyService {}

Property _property(String id) => Property.fromJson(<String, dynamic>{
  'id': id,
  'name': 'Nhà $id',
  'location': 'Quận 7',
  'property_type': 'House',
  'transaction_type': 'Sale',
  'availability': 'Available',
});

void main() {
  test(
    'removes duplicate ids across pages and does not request two pages at once',
    () async {
      final _MockPropertyService service = _MockPropertyService();
      final Completer<PropertyPage> second = Completer<PropertyPage>();
      when(
        () => service.search(
          const PropertyFilters(),
          page: 1,
          pageSize: 12,
          onWaking: any(named: 'onWaking'),
        ),
      ).thenAnswer(
        (_) async => PropertyPage(
          items: <Property>[_property('one')],
          total: 2,
          page: 1,
          pageSize: 12,
        ),
      );
      when(
        () => service.search(
          const PropertyFilters(),
          page: 2,
          pageSize: 12,
          onWaking: any(named: 'onWaking'),
        ),
      ).thenAnswer((_) => second.future);
      final ResultsController controller = ResultsController(
        service,
        const PropertyFilters(),
      );
      await controller.load();

      final Future<void> firstNext = controller.loadNext();
      final Future<void> secondNext = controller.loadNext();
      expect(identical(firstNext, secondNext), isFalse);
      verify(
        () => service.search(
          const PropertyFilters(),
          page: 2,
          pageSize: 12,
          onWaking: any(named: 'onWaking'),
        ),
      ).called(1);
      second.complete(
        PropertyPage(
          items: <Property>[_property('one'), _property('two')],
          total: 2,
          page: 2,
          pageSize: 12,
        ),
      );
      await firstNext;
      await secondNext;
      expect(controller.items.map((Property item) => item.id), <String>[
        'one',
        'two',
      ]);
      expect(controller.hasMore, isFalse);
      controller.dispose();
    },
  );

  test(
    'does not retry a failed next page on every scroll notification',
    () async {
      final _MockPropertyService service = _MockPropertyService();
      when(
        () => service.search(
          const PropertyFilters(),
          page: 1,
          pageSize: 12,
          onWaking: any(named: 'onWaking'),
        ),
      ).thenAnswer(
        (_) async => PropertyPage(
          items: <Property>[_property('one')],
          total: 2,
          page: 1,
          pageSize: 12,
        ),
      );
      when(
        () => service.search(
          const PropertyFilters(),
          page: 2,
          pageSize: 12,
          onWaking: any(named: 'onWaking'),
        ),
      ).thenThrow(
        const ApiException(kind: ApiFailureKind.network, message: 'temporary'),
      );
      final ResultsController controller = ResultsController(
        service,
        const PropertyFilters(),
      );
      await controller.load();
      await controller.loadNext();
      await controller.loadNext();

      verify(
        () => service.search(
          const PropertyFilters(),
          page: 2,
          pageSize: 12,
          onWaking: any(named: 'onWaking'),
        ),
      ).called(1);
      expect(controller.pageErrorMessage, 'temporary');
      controller.dispose();
    },
  );

  test('keeps old items when pull to refresh fails', () async {
    final _MockPropertyService service = _MockPropertyService();
    int pageOneCalls = 0;
    when(
      () => service.search(
        const PropertyFilters(),
        page: 1,
        pageSize: 12,
        onWaking: any(named: 'onWaking'),
      ),
    ).thenAnswer((_) async {
      pageOneCalls++;
      if (pageOneCalls > 1) {
        throw const ApiException(
          kind: ApiFailureKind.network,
          message: 'refresh failed',
        );
      }
      return PropertyPage(
        items: <Property>[_property('one')],
        total: 1,
        page: 1,
        pageSize: 12,
      );
    });
    final ResultsController controller = ResultsController(
      service,
      const PropertyFilters(),
    );
    await controller.load();
    await controller.refresh();

    expect(controller.items.map((item) => item.id), <String>['one']);
    expect(controller.refreshErrorMessage, 'refresh failed');
    controller.dispose();
  });
}
