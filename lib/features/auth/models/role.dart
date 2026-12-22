enum UserRole { user, sales }

UserRole roleFromJson(Object? value) {
  return switch (value) {
    'User' => UserRole.user,
    'Sales' => UserRole.sales,
    _ => throw const FormatException('Unknown role'),
  };
}

String roleToJson(UserRole role) {
  return switch (role) {
    UserRole.user => 'User',
    UserRole.sales => 'Sales',
  };
}
