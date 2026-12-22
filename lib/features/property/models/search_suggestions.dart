import 'project_summary.dart';
import 'property.dart';

class AreaSummary {
  const AreaSummary({required this.name, required this.total});

  final String name;
  final int total;

  factory AreaSummary.fromJson(Map<String, dynamic> json) {
    return AreaSummary(
      name: json['name'] is String ? json['name'] as String : '',
      total: json['total'] is num ? (json['total'] as num).toInt() : 0,
    );
  }
}

class SearchSuggestions {
  const SearchSuggestions({
    required this.projects,
    required this.areas,
    required this.properties,
  });

  final List<ProjectSummary> projects;
  final List<AreaSummary> areas;
  final List<Property> properties;

  factory SearchSuggestions.fromJson(Map<String, dynamic> json) {
    return SearchSuggestions(
      projects: _list(json['projects'], ProjectSummary.fromJson),
      areas: _list(json['areas'], AreaSummary.fromJson),
      properties: _list(json['properties'], Property.fromJson),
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
