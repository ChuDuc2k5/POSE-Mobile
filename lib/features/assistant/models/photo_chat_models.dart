import 'dart:typed_data';

class ChatPhoto {
  const ChatPhoto({
    required this.bytes,
    required this.filename,
    required this.contentType,
  });

  final Uint8List bytes;
  final String filename;
  final String contentType;
}

class PhotoListing {
  const PhotoListing({
    this.image,
    this.isProperty,
    this.readable,
    this.code,
    this.title,
    this.transactionType,
    this.propertyType,
    this.priceVnd,
    this.areaM2,
    this.bedrooms,
    this.location,
    this.legal,
  });

  final int? image;
  final bool? isProperty;
  final bool? readable;
  final String? code;
  final String? title;
  final String? transactionType;
  final String? propertyType;
  final num? priceVnd;
  final num? areaM2;
  final int? bedrooms;
  final String? location;
  final String? legal;

  bool get usable => isProperty == true && readable == true;

  factory PhotoListing.fromJson(Map<String, dynamic> json) => PhotoListing(
    image: _photoInt(json['image']),
    isProperty: _photoBool(json['is_property']),
    readable: _photoBool(json['readable']),
    code: _photoString(json['code']),
    title: _photoString(json['title']),
    transactionType: _photoString(json['transaction_type']),
    propertyType: _photoString(json['property_type']),
    priceVnd: _photoNum(json['price_vnd']),
    areaM2: _photoNum(json['area_m2']),
    bedrooms: _photoInt(json['bedrooms']),
    location: _photoString(json['location']),
    legal: _photoString(json['legal']),
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'image': image,
    'is_property': isProperty,
    'readable': readable,
    'code': code,
    'title': title,
    'transaction_type': transactionType,
    'property_type': propertyType,
    'price_vnd': priceVnd,
    'area_m2': areaM2,
    'bedrooms': bedrooms,
    'location': location,
    'legal': legal,
  };

  PhotoListing copyWith({
    Object? image = _photoUnset,
    Object? isProperty = _photoUnset,
    Object? readable = _photoUnset,
    Object? code = _photoUnset,
    Object? title = _photoUnset,
    Object? transactionType = _photoUnset,
    Object? propertyType = _photoUnset,
    Object? priceVnd = _photoUnset,
    Object? areaM2 = _photoUnset,
    Object? bedrooms = _photoUnset,
    Object? location = _photoUnset,
    Object? legal = _photoUnset,
  }) => PhotoListing(
    image: identical(image, _photoUnset) ? this.image : image as int?,
    isProperty: identical(isProperty, _photoUnset)
        ? this.isProperty
        : isProperty as bool?,
    readable: identical(readable, _photoUnset)
        ? this.readable
        : readable as bool?,
    code: identical(code, _photoUnset) ? this.code : code as String?,
    title: identical(title, _photoUnset) ? this.title : title as String?,
    transactionType: identical(transactionType, _photoUnset)
        ? this.transactionType
        : transactionType as String?,
    propertyType: identical(propertyType, _photoUnset)
        ? this.propertyType
        : propertyType as String?,
    priceVnd: identical(priceVnd, _photoUnset)
        ? this.priceVnd
        : priceVnd as num?,
    areaM2: identical(areaM2, _photoUnset) ? this.areaM2 : areaM2 as num?,
    bedrooms: identical(bedrooms, _photoUnset)
        ? this.bedrooms
        : bedrooms as int?,
    location: identical(location, _photoUnset)
        ? this.location
        : location as String?,
    legal: identical(legal, _photoUnset) ? this.legal : legal as String?,
  );
}

class PhotoColumn {
  const PhotoColumn({
    required this.number,
    required this.images,
    this.origin,
    this.propertyId,
    this.title,
    this.price,
    this.transactionType,
    this.area,
    this.pricePerM2,
    this.bedrooms,
    this.location,
    this.legal,
    this.propertyType,
  });

  final int? number;
  final List<int> images;
  final String? origin;
  final String? propertyId;
  final String? title;
  final num? price;
  final String? transactionType;
  final num? area;
  final num? pricePerM2;
  final int? bedrooms;
  final String? location;
  final String? legal;
  final String? propertyType;

  factory PhotoColumn.fromJson(Map<String, dynamic> json) => PhotoColumn(
    number: _photoInt(json['number']),
    images: _photoInts(json['images']),
    origin: _photoString(json['origin']),
    propertyId: _photoString(json['property_id']),
    title: _photoString(json['title']),
    price: _photoNum(json['price']),
    transactionType: _photoString(json['transaction_type']),
    area: _photoNum(json['area']),
    pricePerM2: _photoNum(json['price_per_m2']),
    bedrooms: _photoInt(json['bedrooms']),
    location: _photoString(json['location']),
    legal: _photoString(json['legal']),
    propertyType: _photoString(json['property_type']),
  );

  bool get isTerava => origin == 'terava';
}

class PhotoHighlight {
  const PhotoHighlight({this.kind, this.number});

  final String? kind;
  final int? number;

  factory PhotoHighlight.fromJson(Map<String, dynamic> json) => PhotoHighlight(
    kind: _photoString(json['kind']),
    number: _photoInt(json['number']),
  );
}

class PhotoComparison {
  const PhotoComparison({this.columns = const [], this.highlights = const []});

  final List<PhotoColumn> columns;
  final List<PhotoHighlight> highlights;

  factory PhotoComparison.fromJson(Map<String, dynamic> json) =>
      PhotoComparison(
        columns: _photoMaps(json['columns'])
            .map(PhotoColumn.fromJson)
            .toList(growable: false),
        highlights: _photoMaps(json['highlights'])
            .map(PhotoHighlight.fromJson)
            .toList(growable: false),
      );
}

enum PhotoStatus { ok, needsGrouping, unreadable, notProperty }

enum PhotoRelation { same, different, unsure }

class PhotoAnswer {
  const PhotoAnswer({
    required this.status,
    required this.relation,
    this.listings = const [],
    this.comparison,
  });

  final PhotoStatus status;
  final PhotoRelation relation;
  final List<PhotoListing> listings;
  final PhotoComparison? comparison;

  factory PhotoAnswer.fromJson(Map<String, dynamic> json) => PhotoAnswer(
    status: _photoStatus(json['status']),
    relation: _photoRelation(json['relation']),
    listings: _photoMaps(json['listings'])
        .map(PhotoListing.fromJson)
        .toList(growable: false),
    comparison: _photoMap(json['comparison']) == null
        ? null
        : PhotoComparison.fromJson(_photoMap(json['comparison'])!),
  );
}

const Object _photoUnset = Object();

String? _photoString(Object? value) => value is String ? value : null;
bool? _photoBool(Object? value) => value is bool ? value : null;
num? _photoNum(Object? value) => value is num ? value : null;
int? _photoInt(Object? value) {
  if (value is! num || !value.isFinite || value != value.truncate()) {
    return null;
  }
  return value.toInt();
}

List<int> _photoInts(Object? value) => value is List
    ? value.map(_photoInt).whereType<int>().toList(growable: false)
    : const <int>[];
List<Map<String, dynamic>> _photoMaps(Object? value) => value is List
    ? value
          .whereType<Map>()
          .map(_photoMap)
          .whereType<Map<String, dynamic>>()
          .toList(growable: false)
    : const <Map<String, dynamic>>[];

Map<String, dynamic>? _photoMap(Object? value) {
  if (value is! Map) return null;
  return <String, dynamic>{
    for (final MapEntry<Object?, Object?> entry in value.entries)
      if (entry.key is String) entry.key as String: entry.value,
  };
}

PhotoStatus _photoStatus(Object? value) {
  switch (value) {
    case 'ok':
      return PhotoStatus.ok;
    case 'needs_grouping':
      return PhotoStatus.needsGrouping;
    case 'unreadable':
      return PhotoStatus.unreadable;
    case 'not_property':
      return PhotoStatus.notProperty;
    default:
      return PhotoStatus.unreadable;
  }
}

PhotoRelation _photoRelation(Object? value) {
  switch (value) {
    case 'same':
      return PhotoRelation.same;
    case 'different':
      return PhotoRelation.different;
    case 'unsure':
      return PhotoRelation.unsure;
    default:
      return PhotoRelation.unsure;
  }
}
