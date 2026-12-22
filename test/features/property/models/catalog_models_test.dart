import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/property/models/home_feed.dart';
import 'package:pose_mobile/features/property/models/project_summary.dart';
import 'package:pose_mobile/features/property/models/property.dart';
import 'package:pose_mobile/features/property/models/property_detail.dart';
import 'package:pose_mobile/features/property/models/property_filters.dart';
import 'package:pose_mobile/features/property/models/property_format.dart';
import 'package:pose_mobile/features/property/models/search_suggestions.dart';

Map<String, dynamic> item({
  Object? price = 1000000000,
  Object? area = 46.7,
  Object? bedrooms = 2,
  Object? bathrooms = 2,
  Object? direction = 'Đông',
}) {
  return <String, dynamic>{
    'id': 'p1',
    'code': 'P-1',
    'name': 'Căn hộ\n  trung tâm',
    'location': 'Quận 1',
    'property_type': 'Apartment',
    'area': area,
    'bedrooms': bedrooms,
    'bathrooms': bathrooms,
    'direction': direction,
    'price': price,
    'currency': 'VND',
    'availability': 'Available',
    'transaction_type': 'Sale',
    'price_period': 'Total',
    'project_id': 'old-id',
    'project_name': 'Old project',
    'cover_id': 'media-1',
  };
}

void main() {
  test('parses the three suggestion groups', () {
    final SearchSuggestions result = SearchSuggestions.fromJson(
      <String, dynamic>{
        'projects': <dynamic>[
          <String, dynamic>{'id': 'a', 'name': 'A', 'area': 'Quận 7'},
        ],
        'areas': <dynamic>[
          <String, dynamic>{'name': 'Quận 7', 'total': 25},
        ],
        'properties': <dynamic>[item()],
      },
    );
    expect(result.projects.single.area, 'Quận 7');
    expect(result.areas.single.total, 25);
    expect(result.properties.single.id, 'p1');
  });

  test('parses the mobile catalogue samples and unknown enums safely', () {
    final Property property = Property.fromJson(<String, dynamic>{
      ...item(),
      'property_type': 'NewType',
      'transaction_type': 'NewTransaction',
      'availability': 'NewAvailability',
    });
    expect(property.propertyType, PropertyType.unknown);
    expect(property.transactionType, TransactionType.unknown);
    expect(property.availability, Availability.unknown);
    expect(property.bathrooms, 2);
    expect(property.direction, 'Đông');

    final HomeFeed feed = HomeFeed.fromJson(<String, dynamic>{
      'total': 532,
      'types': <dynamic>[
        <String, dynamic>{'type': 'Apartment', 'total': 183, 'cover_id': 'm'},
      ],
      'projects': <dynamic>[
        <String, dynamic>{
          'id': 'green-hill',
          'name': 'Green Hill',
          'area': 'Quận 7',
          'total': 14,
        },
      ],
      'latest': <dynamic>[item()],
      'rent': <dynamic>[item(price: 12000000)],
    });
    expect(feed.total, 532);
    expect(feed.types.single.total, 183);
    expect(feed.projects.single.id, 'green-hill');
    expect(feed.projects.single.area, 'Quận 7');
    expect(feed.latest.single.name, 'Căn hộ\n  trung tâm');
  });

  test('formats all price and unit boundaries without invented decimals', () {
    Property propertyWith(Object? price, double? area) =>
        Property.fromJson(item(price: price, area: area));
    expect(priceLabel(propertyWith(null, 46.7)), 'Liên hệ');
    expect(priceLabel(propertyWith(999999999, 46.7)), '1 tỷ');
    expect(priceLabel(propertyWith(1000000000, 46.7)), '1 tỷ');
    expect(priceLabel(propertyWith(4850000000, 46.7)), '4,85 tỷ');
    expect(priceLabel(propertyWith(11500000, 46.7)), '11,5 triệu');
    expect(priceLabel(propertyWith(850000, 46.7)), '850.000 ₫');
    expect(areaLabel(46.7), '46,7 m²');
    expect(unitPriceLabel(propertyWith(3000000000, 45.45)), '~ 66 tr/m²');
    expect(unitPriceLabel(propertyWith(150000000, 45)), '~ 3,3 tr/m²');
    expect(unitPriceLabel(propertyWith(99999999, 45)), isNull);
  });

  test('new filters serialize exact mobile query and count ranges once', () {
    const ProjectSummary project = ProjectSummary(
      id: 'green-hill',
      name: 'Green Hill',
    );
    final PropertyFilters filters = PropertyFilters(
      q: 'căn hộ',
      location: List<String>.filled(121, 'x').join(),
      project: project,
      types: <PropertyType>{PropertyType.apartment, PropertyType.villa},
      transaction: TransactionType.sale,
      minPrice: 1000000000,
      maxPrice: 3000000000,
      minArea: 50,
      maxArea: 100,
      bedrooms: 2,
      availability: Availability.available,
    );
    expect(filters.toQuery(), <String, String>{
      'q': 'căn hộ',
      'location': List<String>.filled(120, 'x').join(),
      'project': 'green-hill',
      'types': 'Apartment,Villa',
      'transaction': 'Sale',
      'minPrice': '1000000000',
      'maxPrice': '3000000000',
      'minArea': '50',
      'maxArea': '100',
      'bedrooms': '2',
      'availability': 'Available',
    });
    expect(filters.activeCount, 7);
    final PropertyFilters cleared = filters.copyWith(
      project: null,
      types: <PropertyType>{},
      sort: null,
    );
    expect(cleared.project, isNull);
    expect(cleared.types, isEmpty);
    expect(cleared.sort, isNull);
    expect(
      filters.copyWith(types: <PropertyType>{PropertyType.villa}),
      isNot(filters),
    );
  });

  test('detail parser keeps optional details and sorts media/documents', () {
    final PropertyDetail detail = PropertyDetail.fromJson(<String, dynamic>{
      'item': item(),
      'details': <String, dynamic>{'bathrooms': 2, 'direction': 'Nam'},
      'amenities': <dynamic>[
        <String, dynamic>{'key': 'pool', 'label': 'Hồ bơi'},
      ],
      'project': null,
      'media': <dynamic>[
        <String, dynamic>{'id': 'b', 'name': 'B', 'sort_order': 2},
        <String, dynamic>{'id': 'a', 'name': 'A', 'sort_order': 1},
      ],
      'documents': <dynamic>[
        <String, dynamic>{'id': 'd', 'name': 'D'},
      ],
    });
    expect(detail.images.map((PropertyMedia value) => value.id), <String>[
      'a',
      'b',
    ]);
    expect(detail.documents.single.isDocument, isTrue);
    expect(detail.details.direction, 'Nam');
    expect(detail.amenities.single.label, 'Hồ bơi');
  });
}
