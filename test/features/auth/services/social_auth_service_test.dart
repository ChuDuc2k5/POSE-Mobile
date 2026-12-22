import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/features/auth/services/auth_api_service.dart';
import 'package:pose_mobile/features/auth/services/facebook_auth_service.dart';
import 'package:pose_mobile/features/auth/services/google_auth_service.dart';
import 'package:pose_mobile/features/auth/services/social_auth_exception.dart';

import '../../../support/test_doubles.dart';

void main() {
  test(
    'Google uses AppConfig, sends the token, and maps cancellation',
    () async {
      final _GoogleProvider provider = _GoogleProvider('google-id-token');
      final FakeHttpAdapter adapter = FakeHttpAdapter(
        (_) async => jsonResponse(<String, dynamic>{
          'accessToken': 'a',
          'refreshToken': 'r',
          'expiresIn': 3600,
          'role': 'User',
          'user': <String, String>{'id': '1', 'email': 'u@e.com', 'name': 'U'},
        }),
      );
      final GoogleAuthService service = GoogleAuthService(
        provider,
        AuthApiService(ApiClient(_dio(adapter), const AppConfig())),
        const AppConfig(googleServerClientIdOverride: 'configured-client-id'),
      );

      await service.signIn();

      expect(provider.initializedWith, 'configured-client-id');
      expect(adapter.requests.single.data, <String, dynamic>{
        'idToken': 'google-id-token',
        'acceptTerms': true,
      });
      provider.failure = const GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
        description: 'cancelled',
      );
      await expectLater(
        service.signIn(),
        throwsA(
          isA<SocialAuthException>().having(
            (SocialAuthException error) => error.kind,
            'kind',
            SocialAuthFailureKind.cancelled,
          ),
        ),
      );
    },
  );

  test(
    'empty Google client ID is unavailable without calling the plugin',
    () async {
      final _GoogleProvider provider = _GoogleProvider('token');
      final GoogleAuthService service = GoogleAuthService(
        provider,
        AuthApiService(ApiClient(Dio(), const AppConfig())),
        const AppConfig(googleServerClientIdOverride: ''),
      );

      await expectLater(
        service.signIn(),
        throwsA(
          isA<ApiException>().having(
            (ApiException error) => error.kind,
            'kind',
            ApiFailureKind.unavailable,
          ),
        ),
      );
      expect(provider.initializedWith, isNull);
      expect(provider.authenticateCalls, 0);
    },
  );

  test('Google preserves a real backend 403 for the controller', () async {
    final _GoogleProvider provider = _GoogleProvider('google-id-token');
    final FakeHttpAdapter adapter = FakeHttpAdapter(
      (_) async => jsonResponse(<String, String>{
        'message': 'Tài khoản quản trị chỉ sử dụng trên web.',
      }, statusCode: 403),
    );
    final GoogleAuthService service = GoogleAuthService(
      provider,
      AuthApiService(ApiClient(_dio(adapter), const AppConfig())),
      const AppConfig(),
    );

    await expectLater(
      service.signIn(),
      throwsA(
        isA<ApiException>().having(
          (ApiException error) => error.kind,
          'kind',
          ApiFailureKind.forbiddenAdmin,
        ),
      ),
    );
  });

  test(
    'Facebook accepts only https login URLs and the exact callback host',
    () async {
      final FakeHttpAdapter adapter = FakeHttpAdapter((
        RequestOptions options,
      ) async {
        if (options.path.endsWith('facebook-start')) {
          return jsonResponse(<String, String>{
            'url': 'https://facebook.test/login',
          });
        }
        return jsonResponse(<String, dynamic>{
          'accessToken': 'a',
          'refreshToken': 'r',
          'expiresIn': 3600,
          'role': 'User',
          'user': <String, String>{'id': '1', 'email': 'u@e.com', 'name': 'U'},
        });
      });
      final _WebAuthenticatorFake web = _WebAuthenticatorFake(
        'terava://auth-callback?code=facebook-code',
      );
      final FacebookAuthService service = FacebookAuthService(
        AuthApiService(ApiClient(_dio(adapter), const AppConfig())),
        web,
      );

      await service.signIn();
      expect(adapter.requests[1].data['code'], 'facebook-code');
      expect(adapter.requests[1].data['codeVerifier'], hasLength(43));
      expect(web.scheme, 'terava');
    },
  );

  test(
    'Facebook maps cancel, email-required, wrong host, and non-https cases',
    () async {
      Future<FacebookAuthService> serviceFor(
        String startUrl,
        String callback,
      ) async {
        final FakeHttpAdapter adapter = FakeHttpAdapter(
          (_) async => jsonResponse(<String, String>{'url': startUrl}),
        );
        return FacebookAuthService(
          AuthApiService(ApiClient(_dio(adapter), const AppConfig())),
          _WebAuthenticatorFake(callback),
        );
      }

      final FacebookAuthService cancelled = await serviceFor(
        'https://facebook.test',
        'terava://auth-callback?error=access_denied',
      );
      await expectLater(
        cancelled.signIn(),
        throwsA(
          isA<SocialAuthException>().having(
            (SocialAuthException error) => error.kind,
            'kind',
            SocialAuthFailureKind.cancelled,
          ),
        ),
      );

      final FacebookAuthService emailRequired = await serviceFor(
        'https://facebook.test',
        'terava://auth-callback?error=access_denied&error_description=email%20required',
      );
      await expectLater(
        emailRequired.signIn(),
        throwsA(
          isA<ApiException>().having(
            (ApiException error) => error.kind,
            'kind',
            ApiFailureKind.facebookEmailRequired,
          ),
        ),
      );

      final FacebookAuthService wrongHost = await serviceFor(
        'https://facebook.test',
        'terava://wrong-host?code=code',
      );
      await expectLater(
        wrongHost.signIn(),
        throwsA(
          isA<ApiException>().having(
            (ApiException error) => error.kind,
            'kind',
            ApiFailureKind.malformed,
          ),
        ),
      );

      final FacebookAuthService insecure = await serviceFor(
        'http://facebook.test',
        'terava://auth-callback?code=code',
      );
      await expectLater(
        insecure.signIn(),
        throwsA(
          isA<ApiException>().having(
            (ApiException error) => error.kind,
            'kind',
            ApiFailureKind.malformed,
          ),
        ),
      );
    },
  );

  test(
    'Facebook treats a plugin CANCELED PlatformException as cancellation',
    () async {
      final FakeHttpAdapter adapter = FakeHttpAdapter(
        (_) async =>
            jsonResponse(<String, String>{'url': 'https://facebook.test'}),
      );
      final FacebookAuthService service = FacebookAuthService(
        AuthApiService(ApiClient(_dio(adapter), const AppConfig())),
        _WebAuthenticatorFake(
          '',
          throwing: PlatformException(code: 'CANCELED'),
        ),
      );

      await expectLater(
        service.signIn(),
        throwsA(
          isA<SocialAuthException>().having(
            (SocialAuthException error) => error.kind,
            'kind',
            SocialAuthFailureKind.cancelled,
          ),
        ),
      );
    },
  );
  test(
    'Facebook reads error parameters from the fragment after validation',
    () async {
      final FakeHttpAdapter adapter = FakeHttpAdapter(
        (_) async =>
            jsonResponse(<String, String>{'url': 'https://facebook.test'}),
      );
      final FacebookAuthService service = FacebookAuthService(
        AuthApiService(ApiClient(_dio(adapter), const AppConfig())),
        _WebAuthenticatorFake(
          'terava://auth-callback#error=access_denied&error_description=cancelled',
        ),
      );

      await expectLater(
        service.signIn(),
        throwsA(
          isA<SocialAuthException>().having(
            (SocialAuthException error) => error.kind,
            'kind',
            SocialAuthFailureKind.cancelled,
          ),
        ),
      );
    },
  );
}

Dio _dio(FakeHttpAdapter adapter) {
  final Dio dio = Dio();
  dio.httpClientAdapter = adapter;
  return dio;
}

class _GoogleProvider implements GoogleIdentityProvider {
  _GoogleProvider(this.token);

  final String token;
  String? initializedWith;
  int authenticateCalls = 0;
  GoogleSignInException? failure;

  @override
  Future<void> initialize(String serverClientId) async {
    initializedWith = serverClientId;
  }

  @override
  Future<String?> authenticate() async {
    authenticateCalls++;
    if (failure != null) {
      throw failure!;
    }
    return token;
  }

  @override
  Future<void> signOut() async {}
}

class _WebAuthenticatorFake implements WebAuthenticator {
  _WebAuthenticatorFake(this.callback, {this.throwing});

  final String callback;
  final PlatformException? throwing;
  String? scheme;

  @override
  Future<String> authenticate({
    required String url,
    required String callbackUrlScheme,
  }) async {
    scheme = callbackUrlScheme;
    if (throwing != null) {
      throw throwing!;
    }
    return callback;
  }
}
