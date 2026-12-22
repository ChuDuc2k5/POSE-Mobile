import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/features/property/models/property_filters.dart';
import 'package:pose_mobile/features/property/models/property.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';
import 'package:pose_mobile/features/search/controllers/filter_controller.dart';

class _MockPropertyService extends Mock implements PropertyService {}

void main() {
  setUpAll(() {
    registerFallbackValue(const PropertyFilters());
  });

  test('starts counting immediately and remains usable on failure', () async {
    final _MockPropertyService service = _MockPropertyService();
    when(() => service.search(any(), pageSize: 1)).thenThrow(
      const ApiException(kind: ApiFailureKind.network, message: 'server down'),
    );
    final FilterController controller = FilterController(
      service,
      const PropertyFilters(),
    );

    controller.change(const PropertyFilters(transaction: TransactionType.sale));
    expect(controller.countState, FilterCountState.loading);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(controller.countState, FilterCountState.error);
    controller.dispose();
  });

  test('reset keeps q and sort but clears the draft filters', () {
    final _MockPropertyService service = _MockPropertyService();
    final FilterController controller = FilterController(
      service,
      const PropertyFilters(
        q: 'villa',
        sort: PropertySort.relevance,
        transaction: TransactionType.sale,
        maxPrice: 3000000000,
      ),
    );
    controller.reset();
    expect(
      controller.draft,
      const PropertyFilters(q: 'villa', sort: PropertySort.relevance),
    );
    controller.dispose();
  });
}
