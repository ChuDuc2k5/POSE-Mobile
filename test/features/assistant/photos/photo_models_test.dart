import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/assistant/models/photo_chat_models.dart';

void main() {
  Map<String, dynamic> listing(Object status) => <String, dynamic>{
    'image': 3.0,
    'is_property': true,
    'readable': true,
    'code': 'A1',
    'title': 'Căn hộ',
    'transaction_type': 'Sale',
    'property_type': 'Apartment',
    'price_vnd': 3000000000,
    'area_m2': 70.5,
    'bedrooms': 2.0,
    'location': 'Quận 7',
    'legal': 'Sổ hồng',
    'status': status,
  };

  test('maps all server statuses explicitly', () {
    expect(
      PhotoAnswer.fromJson(<String, dynamic>{'status': 'ok'}).status,
      PhotoStatus.ok,
    );
    expect(
      PhotoAnswer.fromJson(<String, dynamic>{'status': 'needs_grouping'})
          .status,
      PhotoStatus.needsGrouping,
    );
    expect(
      PhotoAnswer.fromJson(<String, dynamic>{'status': 'unreadable'}).status,
      PhotoStatus.unreadable,
    );
    expect(
      PhotoAnswer.fromJson(<String, dynamic>{'status': 'not_property'}).status,
      PhotoStatus.notProperty,
    );
  });

  test('parses integral doubles and emits exactly the twelve listing keys', () {
    final PhotoListing value = PhotoListing.fromJson(listing('ok'));
    expect(value.image, 3);
    expect(value.bedrooms, 2);
    expect(value.toJson().keys, <String>{
      'image',
      'is_property',
      'readable',
      'code',
      'title',
      'transaction_type',
      'property_type',
      'price_vnd',
      'area_m2',
      'bedrooms',
      'location',
      'legal',
    });
  });

  test('wrong values never throw and copyWith can null a field', () {
    final PhotoAnswer value = PhotoAnswer.fromJson(<String, dynamic>{
      'status': <String>['bad'],
      'relation': 4,
      'listings': <Object>[
        <String, Object>{'image': 3.5},
      ],
      'comparison': <Object, Object>{1: true},
    });
    expect(value.status, PhotoStatus.unreadable);
    expect(value.relation, PhotoRelation.unsure);
    expect(value.listings.single.image, isNull);
    final PhotoListing original = PhotoListing.fromJson(listing('ok'));
    expect(original.copyWith(title: null).title, isNull);
    expect(original.usable, isTrue);
  });
}
