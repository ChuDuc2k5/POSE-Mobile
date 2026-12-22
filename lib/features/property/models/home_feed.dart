import 'project_summary.dart';
import 'property.dart';

class TypeSummary {
  const TypeSummary({required this.type, required this.total, this.coverId});

  final PropertyType type;
  final int total;
  final String? coverId;

  factory TypeSummary.fromJson(Map<String, dynamic> json) {
    return TypeSummary(
      type: propertyTypeFromJson(json['type']),
      total: _int(json['total']),
      coverId: json['cover_id'] is String ? json['cover_id'] as String : null,
    );
  }

  static int _int(Object? value) => value is num ? value.toInt() : 0;
}

class HomeFeed {
  const HomeFeed({
    required this.total,
    required this.types,
    required this.projects,
    required this.latest,
    required this.rent,
  });

  final int total;
  final List<TypeSummary> types;
  final List<ProjectSummary> projects;
  final List<Property> latest;
  final List<Property> rent;

  factory HomeFeed.fromJson(Map<String, dynamic> json) {
    return HomeFeed(
      total: json['total'] is num ? (json['total'] as num).toInt() : 0,
      types: _list(json['types'], TypeSummary.fromJson),
      projects: _list(json['projects'], ProjectSummary.fromJson),
      latest: _list(json['latest'], Property.fromJson),
      rent: _list(json['rent'], Property.fromJson),
    );
  }
}

List<T> _list<T>(Object? value, T Function(Map<String, dynamic>) parse) {
  return value is List
      ? value
            .whereType<Map>()
            .map((Map item) => parse(Map<String, dynamic>.from(item)))
            .toList(growable: false)
      : <T>[];
}
