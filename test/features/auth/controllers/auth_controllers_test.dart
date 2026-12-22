import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/auth/controllers/forgot_password_controller.dart';
import 'package:pose_mobile/features/auth/controllers/auth_state.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';
import 'package:pose_mobile/features/auth/controllers/sign_in_controller.dart';
import 'package:pose_mobile/features/auth/controllers/sign_up_controller.dart';
import 'package:pose_mobile/features/auth/controllers/social_auth_controller.dart';
import 'package:pose_mobile/features/auth/controllers/verify_email_controller.dart';
import 'package:pose_mobile/features/auth/services/auth_api_service.dart';
import 'package:pose_mobile/features/auth/services/facebook_auth_service.dart';
import 'package:pose_mobile/features/auth/services/email_inbox_launcher.dart';
import 'package:pose_mobile/features/auth/services/google_auth_service.dart';
import 'package:pose_mobile/features/auth/services/session_storage.dart';

import '../../../support/test_doubles.dart';

void main() {
  test('sign-in refuses empty and overlong passwords locally', () async {
    final FakeHttpAdapter adapter = _adapter(
      (_) async => jsonResponse(<String, String>{'message': 'unused'}),
    );
    final SignInController controller = _signInController(adapter);

    expect(await controller.signIn('user@example.com', ''), isFalse);
    expect(controller.passwordError, isNotNull);
    expect(adapter.requests, isEmpty);
    expect(await controller.signIn('user@example.com', 'x' * 129), isFalse);
    expect(adapter.requests, isEmpty);
  });

  test(
    'double submit sends one request and dispose during request is safe',
    () async {
      final Completer<ResponseBody> response = Completer<ResponseBody>();
      final FakeHttpAdapter adapter = _adapter((_) async => response.future);
      final SignInController controller = _signInController(adapter);
      final Future<bool> first = controller.signIn(
        'user@example.com',
        'secret',
      );
      for (
        int attempt = 0;
        attempt < 10 && adapter.requests.isEmpty;
        attempt++
      ) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(await controller.signIn('user@example.com', 'secret'), isFalse);
      expect(adapter.requests, hasLength(1));
      controller.dispose();
      response.complete(_sessionResponse());
      expect(await first, isTrue);
    },
  );

  test('sign-up validation has separate field and terms errors', () async {
    final FakeHttpAdapter adapter = _adapter(
      (_) async => jsonResponse(<String, String>{'message': 'unused'}),
    );
    final SignUpController controller = SignUpController(
      AuthApiService(ApiClient(_dio(adapter), const AppConfig())),
    );

    expect(
      await controller.submit('A', 'bad', 'short', 'different', false),
      isFalse,
    );
    expect(controller.nameError, isNotNull);
    expect(controller.emailError, isNotNull);
    expect(controller.passwordError, isNotNull);
    expect(controller.confirmPasswordError, isNotNull);
    expect(controller.termsError, isNotNull);
    expect(controller.formError, isNull);
    expect(adapter.requests, isEmpty);
  });

  test('forgot password exposes the server message', () async {
    final FakeHttpAdapter adapter = _adapter(
      (_) async =>
          jsonResponse(<String, String>{'message': 'neutral server message'}),
    );
    final ForgotPasswordController controller = ForgotPasswordController(
      AuthApiService(ApiClient(_dio(adapter), const AppConfig())),
    );

    expect(await controller.submit(' User@example.com '), isTrue);
    expect(controller.successMessage, 'neutral server message');
  });

  test(
    'forgot password exposes the retry state only after a successful request',
    () async {
      bool succeed = false;
      final FakeHttpAdapter adapter = _adapter((_) async {
        if (!succeed) {
          return jsonResponse(<String, String>{
            'message': 'failed',
          }, statusCode: 503);
        }
        return jsonResponse(<String, String>{'message': 'neutral server text'});
      });
      final ForgotPasswordController controller = ForgotPasswordController(
        AuthApiService(ApiClient(_dio(adapter), const AppConfig())),
      );

      expect(await controller.submit('user@example.com'), isFalse);
      expect(controller.successMessage, isNull);
      succeed = true;
      expect(await controller.submit('user@example.com'), isTrue);
      expect(controller.successMessage, 'neutral server text');
    },
  );

  test(
    'terms stop social requests and active method prevents double taps',
    () async {
      final FakeHttpAdapter adapter = _adapter((_) async => _sessionResponse());
      final AuthApiService api = AuthApiService(
        ApiClient(_dio(adapter), const AppConfig()),
      );
      final SocialAuthController controller = SocialAuthController(
        SessionController(
          SessionStorage(MemorySecureStore()),
          api: api,
          googleSignOut: () async {},
        ),
        GoogleAuthService(_GoogleFakeProvider(), api, const AppConfig()),
        FacebookAuthService(
          api,
          _WebFakeAuthenticator('terava://auth-callback?code=x'),
        ),
        successDelay: Duration.zero,
      );

      expect(await controller.signIn(AuthMethod.google), isFalse);
      expect(controller.termsError, isNotNull);
      expect(adapter.requests, isEmpty);
      controller.setTerms(true);
      final Future<bool> first = controller.signIn(AuthMethod.google);
      expect(await controller.signIn(AuthMethod.facebook), isFalse);
      expect(await first, isTrue);
      expect(controller.stage, AuthStage.success);
    },
  );

  test('verify email keeps the address, returns server errors, and restarts only on success', () async {
    bool succeed = false;
    final FakeHttpAdapter adapter = _adapter((_) async {
      if (succeed) {
        return jsonResponse(<String, String>{'message': 'resend message'});
      }
      return jsonResponse(<String, String>{
        'message': 'server error',
      }, statusCode: 400);
    });
    final VerifyEmailController controller = VerifyEmailController(
      AuthApiService(ApiClient(_dio(adapter), const AppConfig())),
      _InboxFake(),
    );
    controller.start(' User@example.com ');
    controller.seconds = 0;
    expect(await controller.resend(), isFalse);
    expect(controller.email, 'user@example.com');
    expect(controller.error, 'server error');
    expect(controller.seconds, 0);
    succeed = true;
    expect(await controller.resend(), isTrue);
    expect(controller.successMessage, 'resend message');
    expect(controller.seconds, 45);
    controller.dispose();
  });

  test(
    'verify email resend records its body and inbox failures are visible',
    () async {
      final FakeHttpAdapter adapter = _adapter(
        (_) async => jsonResponse(<String, String>{'message': 'resent'}),
      );
      final _InboxFake inbox = _InboxFake()..throwError = true;
      final VerifyEmailController controller = VerifyEmailController(
        AuthApiService(ApiClient(_dio(adapter), const AppConfig())),
        inbox,
      );
      controller.start(' User@example.com ');
      controller.seconds = 0;
      expect(await controller.resend(), isTrue);
      expect(adapter.requests.single.data, <String, String>{
        'email': 'user@example.com',
      });
      await controller.openInbox();
      expect(inbox.calls, 1);
      expect(controller.error, isNotNull);
      controller.dispose();
    },
  );
}

SignInController _signInController(FakeHttpAdapter adapter) {
  final AuthApiService api = AuthApiService(
    ApiClient(_dio(adapter), const AppConfig()),
  );
  final SessionController session = SessionController(
    SessionStorage(MemorySecureStore()),
    api: api,
    googleSignOut: () async {},
  );
  return SignInController(api, session);
}

Dio _dio(FakeHttpAdapter adapter) {
  final Dio dio = Dio();
  dio.httpClientAdapter = adapter;
  return dio;
}

FakeHttpAdapter _adapter(
  Future<ResponseBody> Function(RequestOptions) handler,
) {
  return FakeHttpAdapter(handler);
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
      'name': 'User',
    },
  });
}

class _InboxFake implements EmailInboxLauncher {
  int calls = 0;
  bool throwError = false;

  @override
  Future<void> open() async {
    calls++;
    if (throwError) {
      throw StateError('inbox unavailable');
    }
  }
}

class _GoogleFakeProvider implements GoogleIdentityProvider {
  @override
  Future<void> initialize(String serverClientId) async {}

  @override
  Future<String?> authenticate() async => 'id-token';

  @override
  Future<void> signOut() async {}
}

class _WebFakeAuthenticator implements WebAuthenticator {
  _WebFakeAuthenticator(this.callback);

  final String callback;

  @override
  Future<String> authenticate({
    required String url,
    required String callbackUrlScheme,
  }) async {
    return callback;
  }
}
