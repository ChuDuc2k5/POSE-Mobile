class AuthUser {
  const AuthUser({required this.id, required this.email, required this.name});

  final String id;
  final String email;
  final String name;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final Object? id = json['id'];
    final Object? email = json['email'];
    final Object? name = json['name'];
    if (id is! String || email is! String || name is! String) {
      throw const FormatException('Invalid user');
    }
    return AuthUser(id: id, email: email, name: name);
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{'id': id, 'email': email, 'name': name};
  }
}
