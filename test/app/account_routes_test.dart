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
  test(
    'sales can open account routes but are redirected from voice assistant',
    () async {
      final SessionController sales = _controller();
      await sales.setSession(_session(UserRole.sales));

      expect(sessionRedirect(sales, AppRoutePaths.accountRoot), isNull);
      expect(sessionRedirect(sales, AppRoutePaths.profile), isNull);
      expect(
        sessionRedirect(sales, AppRoutePaths.assistantVoice),
        AppRoutePaths.salesHome,
      );
    },
  );

  test('users can open voice assistant', () async {
    final SessionController user = _controller();
    await user.setSession(_session(UserRole.user));

    expect(sessionRedirect(user, AppRoutePaths.assistantVoice), isNull);
  });
}

SessionController _controller() {
  final Dio dio = Dio()
    ..httpClientAdapter = FakeHttpAdapter(
      (_) async => jsonResponse(<String, String>{'message': 'ok'}),
    );
  return SessionController(
    SessionStorage(MemorySecureStore()),
    api: AuthApiService(ApiClient(dio, const AppConfig())),
    googleSignOut: () async {},
  );
}

Session _session(UserRole role) => Session(
  accessToken: 'access',
  refreshToken: 'refresh',
  expiresAt: DateTime.utc(2027),
  role: role,
  user: const AuthUser(id: '1', email: 'user@example.com', name: 'User'),
);
