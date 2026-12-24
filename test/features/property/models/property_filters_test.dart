import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/property/models/detail_choices.dart';
import 'package:pose_mobile/features/property/models/property_filters.dart';

void main() {
  const PropertyFilters filters = PropertyFilters(
    bathrooms: 2,
    directions: <HomeDirection>{HomeDirection.east, HomeDirection.southEast},
    legal: <LegalPaper>{LegalPaper.pinkBook},
    furniture: <FurnitureLevel>{FurnitureLevel.full},
  );

  test('the detail filters reach the query and the badge', () {
    expect(filters.toQuery(), <String, String>{
      'bathrooms': '2',
      'directions': 'East,SouthEast',
      'legal': 'PinkBook',
      'furniture': 'Full',
    });
    expect(filters.activeCount, 4);
    expect(const PropertyFilters().toQuery(), isEmpty);
    expect(const PropertyFilters().activeCount, 0);
  });

  test('copies, clears and compares by value', () {
    expect(filters.copyWith(), filters);
    expect(filters.copyWith().hashCode, filters.hashCode);
    expect(filters.copyWith(bathrooms: null).bathrooms, isNull);
    expect(filters.copyWith(legal: <LegalPaper>{}), isNot(filters));
    expect(
      filters.copyWith(
        directions: <HomeDirection>{
          HomeDirection.southEast,
          HomeDirection.east,
        },
      ),
      filters,
    );
  });
}
