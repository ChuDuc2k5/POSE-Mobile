import '../../property/models/property.dart';

/// A bookmark. [property] is null once the listing is no longer public.
class SavedProperty {
  const SavedProperty({required this.id, required this.property});

  final String id;
  final Property? property;

  static SavedProperty? fromJson(Map<String, dynamic> json) {
    final Object? id = json['property_id'];
    if (id is! String || id.isEmpty) return null;
    final Object? property = json['property'];
    return SavedProperty(
      id: id,
      property: property is Map
          ? Property.fromJson(Map<String, dynamic>.from(property))
          : null,
    );
  }
}

class SavedPropertyPage {
  const SavedPropertyPage({required this.items, required this.hasMore});

  final List<SavedProperty> items;
  final bool hasMore;

  factory SavedPropertyPage.fromJson(
    Map<String, dynamic> json, {
    required int page,
    required int pageSize,
  }) {
    final Object? rows = json['items'];
    final List<Map> raw = rows is List
        ? rows.whereType<Map>().toList()
        : const <Map>[];
    final Object? total = json['total'];
    return SavedPropertyPage(
      items: raw
          .map((row) => SavedProperty.fromJson(Map<String, dynamic>.from(row)))
          .nonNulls
          .toList(),
      hasMore:
          raw.isNotEmpty &&
          (total is num ? page * pageSize < total : raw.length >= pageSize),
    );
  }
}

enum SavedSort {
  newest('Mới lưu nhất'),
  priceAscending('Giá tăng dần'),
  priceDescending('Giá giảm dần');

  const SavedSort(this.label);

  final String label;
}
