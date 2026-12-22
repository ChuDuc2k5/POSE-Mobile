import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/auth/controllers/auth_state.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';
import 'package:pose_mobile/features/auth/controllers/social_auth_controller.dart';
import 'package:pose_mobile/features/auth/models/session.dart';
import 'package:pose_mobile/features/auth/services/auth_api_service.dart';
import 'package:pose_mobile/features/auth/services/facebook_auth_service.dart';
import 'package:pose_mobile/features/auth/services/google_auth_service.dart';
import 'package:pose_mobile/features/auth/services/session_storage.dart';

import '../../../support/test_doubles.dart';

void main() {
  test('session persistence failure resets the social success state', () async {
    final AuthApiService api = _api((RequestOptions _) async {
      return _sessionResponse();
    });
    final SocialAuthController controller = SocialAuthController(
      _ThrowingSessionController(api),
      GoogleAuthService(_GoogleProvider(), api, const AppConfig()),
      FacebookAuthService(api, _WebAuthenticator()),
      successDelay: Duration.zero,
    )..setTerms(true);

    expect(await controller.signIn(AuthMethod.google), isFalse);
    expect(controller.stage, AuthStage.idle);
    expect(controller.signedInUser, isNull);
    expect(controller.completedMethod, AuthMethod.none);
    expect(controller.formError, isNotNull);
    controller.dispose();
  });

  test('cancelling Google gives feedback without a form error', () async {
    final AuthApiService api = _api((RequestOptions _) async {
      return _sessionResponse();
    });
    final SocialAuthController controller = SocialAuthController(
      SessionController(
        SessionStorage(MemorySecureStore()),
        api: api,
        googleSignOut: () async {},
      ),
      GoogleAuthService(_CancelledGoogleProvider(), api, const AppConfig()),
      FacebookAuthService(api, _WebAuthenticator()),
      successDelay: Duration.zero,
    )..setTerms(true);

    expect(await controller.signIn(AuthMethod.google), isFalse);
    expect(controller.wasCancelled, isTrue);
    expect(controller.feedback, isNotNull);
    expect(controller.formError, isNull);
    expect(controller.busy, isFalse);
    controller.dispose();
  });

  test(
    '429 provider lockout expires and other providers remain usable',
    () async {
      bool firstGoogleRequest = true;
      final AuthApiService api = _api((RequestOptions options) async {
        if (options.path.endsWith('/auth/mobile/google') &&
            firstGoogleRequest) {
          firstGoogleRequest = false;
          return jsonResponse(<String, String>{
            'message': 'Thử lại sau.',
          }, statusCode: 429);
        }
        if (options.path.endsWith('/auth/mobile/facebook-start')) {
          return jsonResponse(<String, String>{'url': 'https://facebook.test'});
        }
        return _sessionResponse();
      });
      final SocialAuthController controller = SocialAuthController(
        SessionController(
          SessionStorage(MemorySecureStore()),
          api: api,
          googleSignOut: () async {},
        ),
        GoogleAuthService(_GoogleProvider(), api, const AppConfig()),
        FacebookAuthService(api, _WebAuthenticator()),
        successDelay: Duration.zero,
        rateLimitCooldown: const Duration(milliseconds: 500),
      )..setTerms(true);

      expect(await controller.signIn(AuthMethod.google), isFalse);
      expect(controller.isDisabled(AuthMethod.google), isTrue);
      expect(await controller.signIn(AuthMethod.facebook), isTrue);
      expect(controller.isDisabled(AuthMethod.facebook), isFalse);

      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(controller.isDisabled(AuthMethod.google), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect(controller.isDisabled(AuthMethod.google), isFalse);
      expect(await controller.signIn(AuthMethod.google), isTrue);
      controller.dispose();
    },
  );
}

AuthApiService _api(Future<ResponseBody> Function(RequestOptions) handler) {
  final Dio dio = Dio()..httpClientAdapter = FakeHttpAdapter(handler);
  return AuthApiService(ApiClient(dio, const AppConfig()));
}

ResponseBody _sessionResponse() {
  return jsonResponse(<String, dynamic>{
    'accessToken': 'access',
    'refreshToken': 'refresh',
    'expiresIn': 3600,
    'role': 'User',
    'user': <String, String>{
      'id': '1',
      'email': 'user@example.com',
      'name': 'Minh Tu',
    },
  });
}

class _ThrowingSessionController extends SessionController {
  _ThrowingSessionController(AuthApiService api)
    : super(_ThrowingSessionStorage(), api: api, googleSignOut: () async {});

  @override
  Future<void> setSession(Session value) async {
    await storage.write(value);
  }
}

class _ThrowingSessionStorage extends SessionStorage {
  _ThrowingSessionStorage() : super(MemorySecureStore());

  @override
  Future<void> write(Session value) async {
    throw StateError('persistence failed');
  }
}

class _GoogleProvider implements GoogleIdentityProvider {
  @override
  Future<void> initialize(String serverClientId) async {}

  @override
  Future<String?> authenticate() async => 'id-token';

  @override
  Future<void> signOut() async {}
}

class _CancelledGoogleProvider extends _GoogleProvider {
  @override
  Future<String?> authenticate() async {
    throw const GoogleSignInException(code: GoogleSignInExceptionCode.canceled);
  }
}

class _WebAuthenticator implements WebAuthenticator {
  @override
  Future<String> authenticate({
    required String url,
    required String callbackUrlScheme,
  }) async {
    return 'terava://auth-callback?code=code';
  }
}
