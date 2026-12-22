import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/app/router.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/router/app_routes.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';
import 'package:pose_mobile/features/auth/models/role.dart';
import 'package:pose_mobile/features/auth/models/session.dart';
import 'package:pose_mobile/features/auth/models/user.dart';
import 'package:pose_mobile/features/auth/services/auth_api_service.dart';
import 'package:pose_mobile/features/auth/services/session_storage.dart';

import '../support/test_doubles.dart';

void main() {
  test('signed-out users reach auth only', () async {
    final SessionController session = _controller();
    await session.restore();

    expect(sessionRedirect(session, AppRoutePaths.welcome), isNull);
    expect(sessionRedirect(session, AppRoutePaths.signIn), isNull);
    expect(
      sessionRedirect(session, AppRoutePaths.userHome),
      AppRoutePaths.welcome,
    );
  });

  test('restored users leave splash for their role home', () async {
    final SessionController session = _controller();
    await session.setSession(_session(UserRole.user));

    expect(
      sessionRedirect(session, AppRoutePaths.splash),
      AppRoutePaths.userHome,
    );
    expect(
      sessionRedirect(session, AppRoutePaths.salesHome),
      AppRoutePaths.userHome,
    );
  });

  test('signed-in sales users are kept on the sales home', () async {
    final SessionController session = _controller();
    await session.setSession(_session(UserRole.sales));

    expect(
      sessionRedirect(session, AppRoutePaths.splash),
      AppRoutePaths.salesHome,
    );
    expect(sessionRedirect(session, AppRoutePaths.salesHome), isNull);
  });

  test('acknowledging a restore failure returns to a usable sign-in state', () {
    final SessionController session = _controller();
    session.acknowledgeFailure();

    expect(session.failure, isNull);
    expect(session.reason, isNull);
  });
}

SessionController _controller() {
  final Dio dio = Dio()
    ..httpClientAdapter = FakeHttpAdapter((_) async {
      return jsonResponse(<String, String>{'message': 'ok'});
    });
  return SessionController(
    SessionStorage(MemorySecureStore()),
    api: AuthApiService(ApiClient(dio, const AppConfig())),
    googleSignOut: () async {},
  );
}

Session _session(UserRole role) {
  return Session(
    accessToken: 'access',
    refreshToken: 'refresh',
    expiresAt: DateTime.utc(2027),
    role: role,
    user: const AuthUser(id: '1', email: 'user@example.com', name: 'User'),
  );
}
