class SavedHome {
  const SavedHome({required this.id, required this.name});
  final String id;
  final String name;

  static SavedHome? fromJson(Map<String, dynamic> json) {
    final Object? id = json['property_id'];
    final Object? raw = json['property'];
    if (id is! String || raw is! Map) return null;
    final Map<String, dynamic> property = Map<String, dynamic>.from(raw);
    final Object? name = property['name'];
    if (name is! String || name.trim().isEmpty) return null;
    return SavedHome(id: id, name: name);
  }
}
