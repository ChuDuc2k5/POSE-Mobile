class ProjectSummary {
  const ProjectSummary({
    required this.id,
    required this.name,
    this.area,
    this.total,
    this.coverId,
  });

  final String id;
  final String name;
  final String? area;
  final int? total;
  final String? coverId;

  factory ProjectSummary.fromJson(Map<String, dynamic> json) {
    final Object? total = json['total'];
    return ProjectSummary(
      id: _string(json['id']) ?? '',
      name: _string(json['name']) ?? '',
      area: _string(json['area']),
      total: total is num ? total.toInt() : null,
      coverId: _string(json['cover_id']),
    );
  }

  static String? _string(Object? value) {
    return value is String && value.isNotEmpty ? value : null;
  }

  @override
  bool operator ==(Object other) => other is ProjectSummary && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
