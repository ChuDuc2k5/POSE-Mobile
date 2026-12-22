enum AuthPageDirection { forward, back }

class AuthNavigationExtra {
  const AuthNavigationExtra({
    this.initialSignUp,
    this.email,
    this.direction = AuthPageDirection.forward,
  });

  final bool? initialSignUp;
  final String? email;
  final AuthPageDirection direction;
}
