import 'project_summary.dart';
import 'property.dart';

class PropertyDetails {
  const PropertyDetails({
    this.bathrooms,
    this.direction,
    this.floor,
    this.floors,
    this.legal,
    this.furniture,
  });

  final int? bathrooms;
  final String? direction;
  final int? floor;
  final int? floors;
  final String? legal;
  final String? furniture;

  factory PropertyDetails.fromJson(Map<String, dynamic> json) {
    return PropertyDetails(
      bathrooms: _int(json['bathrooms']),
      direction: _string(json['direction']),
      floor: _int(json['floor']),
      floors: _int(json['floors']),
      legal: _string(json['legal']),
      furniture: _string(json['furniture']),
    );
  }
}

class Amenity {
  const Amenity({required this.key, required this.label});

  final String key;
  final String label;

  factory Amenity.fromJson(Map<String, dynamic> json) {
    return Amenity(
      key: json['key'] is String ? json['key'] as String : '',
      label: json['label'] is String ? json['label'] as String : '',
    );
  }
}

class PropertyMedia {
  const PropertyMedia({
    required this.id,
    required this.name,
    this.mediaType = 'Image',
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final String mediaType;
  final int sortOrder;

  bool get isImage => mediaType.toLowerCase() == 'image';
  bool get isDocument => mediaType.toLowerCase() == 'document';

  factory PropertyMedia.fromJson(
    Map<String, dynamic> json, {
    String mediaType = 'Image',
  }) {
    return PropertyMedia(
      id: _string(json['id']) ?? '',
      name: _string(json['name']) ?? '',
      mediaType: json['media_type'] is String
          ? json['media_type'] as String
          : mediaType,
      sortOrder: _int(json['sort_order']) ?? 0,
    );
  }
}

class PropertyDetail {
  const PropertyDetail({
    required this.item,
    required this.details,
    required this.amenities,
    required this.project,
    required this.media,
    required this.documents,
  });

  final Property item;
  final PropertyDetails details;
  final List<Amenity> amenities;
  final ProjectSummary? project;
  final List<PropertyMedia> media;
  final List<PropertyMedia> documents;

  List<PropertyMedia> get images => _sorted(media);

  factory PropertyDetail.fromJson(Map<String, dynamic> json) {
    final Object? item = json['item'];
    return PropertyDetail(
      item: Property.fromJson(
        item is Map ? Map<String, dynamic>.from(item) : <String, dynamic>{},
      ),
      details: PropertyDetails.fromJson(_map(json['details'])),
      amenities: _list(json['amenities'], Amenity.fromJson),
      project: json['project'] is Map
          ? ProjectSummary.fromJson(
              Map<String, dynamic>.from(json['project'] as Map),
            )
          : null,
      media: _media(json['media'], mediaType: 'Image'),
      documents: _media(json['documents'], mediaType: 'Document'),
    );
  }

  static Map<String, dynamic> _map(Object? value) {
    return value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
  }

  static List<PropertyMedia> _media(
    Object? value, {
    required String mediaType,
  }) {
    return value is List
        ? value
              .whereType<Map>()
              .map(
                (Map item) => PropertyMedia.fromJson(
                  Map<String, dynamic>.from(item),
                  mediaType: mediaType,
                ),
              )
              .toList(growable: false)
        : const <PropertyMedia>[];
  }

  static List<T> _list<T>(
    Object? value,
    T Function(Map<String, dynamic>) parse,
  ) {
    return value is List
        ? value
              .whereType<Map>()
              .map((Map item) => parse(Map<String, dynamic>.from(item)))
              .toList(growable: false)
        : <T>[];
  }

  static List<PropertyMedia> _sorted(Iterable<PropertyMedia> values) {
    final List<PropertyMedia> result = values.toList()
      ..sort(
        (PropertyMedia a, PropertyMedia b) =>
            a.sortOrder.compareTo(b.sortOrder),
      );
    return List<PropertyMedia>.unmodifiable(result);
  }
}

String? _string(Object? value) =>
    value is String && value.isNotEmpty ? value : null;

int? _int(Object? value) => value is num ? value.toInt() : null;
