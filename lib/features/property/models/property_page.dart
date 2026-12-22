import 'property.dart';

class PropertyPage {
  const PropertyPage({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  final List<Property> items;
  final int total;
  final int page;
  final int pageSize;

  factory PropertyPage.fromJson(Map<String, dynamic> json) {
    return PropertyPage(
      items: _properties(json['items']),
      total: _int(json['total']),
      page: _int(json['page'], fallback: 1),
      pageSize: _int(json['pageSize']),
    );
  }

  static List<Property> _properties(Object? value) {
    return value is List
        ? value
              .whereType<Map>()
              .map(
                (Map item) =>
                    Property.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList(growable: false)
        : const <Property>[];
  }

  static int _int(Object? value, {int fallback = 0}) {
    return value is num ? value.toInt() : fallback;
  }
}
