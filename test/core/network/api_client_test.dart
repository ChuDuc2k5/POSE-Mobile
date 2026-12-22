import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/features/auth/services/auth_api_service.dart';

import '../../support/test_doubles.dart';

void main() {
  test('sends the exact contract bodies and native headers', () async {
    final FakeHttpAdapter adapter = FakeHttpAdapter((
      RequestOptions options,
    ) async {
      if (options.path.endsWith('facebook-start')) {
        return jsonResponse(<String, String>{'url': 'https://facebook.test'});
      }
      if (options.path.endsWith('signout')) {
        return jsonResponse(<String, String>{'message': 'Đã đăng xuất.'});
      }
      if (options.path.endsWith('signup') ||
          options.path.endsWith('resend') ||
          options.path.endsWith('forgot-password')) {
        return jsonResponse(<String, String>{'message': 'server message'});
      }
      return jsonResponse(<String, dynamic>{
        'accessToken': 'a',
        'refreshToken': 'r',
        'expiresIn': 3600,
        'role': 'User',
        'user': <String, String>{
          'id': '1',
          'email': 'user@example.com',
          'name': 'Minh',
        },
      });
    });
    final Dio dio = Dio();
    dio.httpClientAdapter = adapter;
    final AuthApiService api = AuthApiService(
      ApiClient(dio, const AppConfig()),
    );

    await api.signIn(' User@Example.com ', 'password');
    await api.google('google-token');
    await api.facebook('facebook-code', 'verifier');
    await api.facebookStart('challenge');
    await api.refresh('refresh-token');
    await api.signOut('access-token');
    await api.signUp(
      name: ' Minh ',
      email: ' User@Example.com ',
      password: 'password',
      confirmPassword: 'password',
    );
    await api.resend(' User@Example.com ');
    await api.forgot(' User@Example.com ');

    expect(
      adapter.requests.map((RequestOptions request) => request.path),
      <String>[
        '/auth/mobile/signin',
        '/auth/mobile/google',
        '/auth/mobile/facebook',
        '/auth/mobile/facebook-start',
        '/auth/mobile/refresh',
        '/auth/mobile/signout',
        '/auth/signup',
        '/auth/resend',
        '/auth/forgot-password',
      ],
    );
    expect(adapter.requests[0].data, <String, dynamic>{
      'email': 'user@example.com',
      'password': 'password',
    });
    expect(adapter.requests[1].data, <String, dynamic>{
      'idToken': 'google-token',
      'acceptTerms': true,
    });
    expect(adapter.requests[2].data, <String, dynamic>{
      'code': 'facebook-code',
      'codeVerifier': 'verifier',
    });
    expect(adapter.requests[3].data, <String, dynamic>{
      'codeChallenge': 'challenge',
      'acceptTerms': true,
    });
    expect(adapter.requests[4].data, <String, dynamic>{
      'refreshToken': 'refresh-token',
    });
    expect(adapter.requests[5].data, isNull);
    expect(adapter.requests[5].headers['Authorization'], 'Bearer access-token');
    expect(adapter.requests[6].data, <String, dynamic>{
      'name': 'Minh',
      'email': 'user@example.com',
      'password': 'password',
      'confirmPassword': 'password',
      'acceptTerms': true,
    });
    expect(adapter.requests[7].data, <String, dynamic>{
      'email': 'user@example.com',
    });
    expect(adapter.requests[8].data, <String, dynamic>{
      'email': 'user@example.com',
    });
    for (final RequestOptions request in adapter.requests) {
      expect(request.headers['X-POSE-Client'], 'mobile');
      expect(request.headers['Content-Type'], 'application/json');
      expect(request.headers.containsKey('Origin'), isFalse);
    }
  });

  test(
    'maps typed failures, preserves server messages, and safely reads codes',
    () async {
      Future<void> expectFailure(
        int status,
        Object body,
        ApiFailureKind kind,
        String message,
      ) async {
        final Dio dio = Dio();
        dio.httpClientAdapter = FakeHttpAdapter(
          (_) async => jsonResponse(body, statusCode: status),
        );
        final ApiClient client = ApiClient(dio, const AppConfig());
        await expectLater(
          client.post('/auth/mobile/signin', body: <String, dynamic>{}),
          throwsA(
            isA<ApiException>()
                .having((ApiException error) => error.kind, 'kind', kind)
                .having(
                  (ApiException error) => error.message,
                  'message',
                  message,
                )
                .having((ApiException error) => error.status, 'status', status),
          ),
        );
      }

      await expectFailure(
        400,
        <String, String>{'message': 'bad'},
        ApiFailureKind.validation,
        'bad',
      );
      await expectFailure(
        401,
        <String, String>{'message': 'unauthorized'},
        ApiFailureKind.unauthorized,
        'unauthorized',
      );
      await expectFailure(
        403,
        <String, String>{'message': 'Tài khoản quản trị chỉ sử dụng trên web.'},
        ApiFailureKind.forbiddenAdmin,
        'Tài khoản quản trị chỉ sử dụng trên web.',
      );
      await expectFailure(
        403,
        <String, String>{
          'message': 'Tài khoản đã bị vô hiệu hóa hoặc phiên không còn hợp lệ.',
        },
        ApiFailureKind.forbiddenDisabled,
        'Tài khoản đã bị vô hiệu hóa hoặc phiên không còn hợp lệ.',
      );
      await expectFailure(
        403,
        <String, String>{'message': 'forbidden'},
        ApiFailureKind.forbidden,
        'forbidden',
      );
      await expectFailure(
        422,
        <String, dynamic>{
          'code': 'FACEBOOK_EMAIL_REQUIRED',
          'message': 'email required',
        },
        ApiFailureKind.facebookEmailRequired,
        'email required',
      );
      await expectFailure(
        429,
        <String, String>{'message': 'slow down'},
        ApiFailureKind.rateLimited,
        'slow down',
      );
      await expectFailure(
        503,
        <String, String>{'message': 'down'},
        ApiFailureKind.unavailable,
        'down',
      );
      await expectFailure(
        400,
        <String, Object>{'code': 123, 'message': 'safe'},
        ApiFailureKind.validation,
        'safe',
      );
    },
  );

  test(
    'maps send timeout and connection failures to network Vietnamese text',
    () async {
      for (final DioExceptionType type in <DioExceptionType>[
        DioExceptionType.sendTimeout,
        DioExceptionType.connectionError,
      ]) {
        final Dio dio = Dio();
        dio.httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
          throw DioException(requestOptions: options, type: type);
        });
        final ApiClient client = ApiClient(dio, const AppConfig());
        await expectLater(
          client.post('/auth/mobile/signin'),
          throwsA(
            isA<ApiException>()
                .having(
                  (ApiException error) => error.kind,
                  'kind',
                  ApiFailureKind.network,
                )
                .having(
                  (ApiException error) => error.message,
                  'message',
                  type == DioExceptionType.sendTimeout
                      ? 'Máy chủ phản hồi quá lâu. Vui lòng thử lại.'
                      : 'Không có kết nối mạng. Vui lòng kiểm tra và thử lại.',
                ),
          ),
        );
      }
    },
  );

  test('maps unknown socket and TLS errors to network failures', () async {
    for (final Object error in <Object>[
      const SocketException('socket closed'),
      const HandshakeException('TLS handshake failed'),
    ]) {
      final Dio dio = Dio();
      dio.httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          error: error,
        );
      });
      await expectLater(
        ApiClient(dio, const AppConfig()).post('/auth/mobile/signin'),
        throwsA(
          isA<ApiException>().having(
            (ApiException exception) => exception.kind,
            'kind',
            ApiFailureKind.network,
          ),
        ),
      );
    }
  });

  test(
    'returns a generic malformed failure for non-JSON success and 502 bodies',
    () async {
      final Dio malformedDio = Dio();
      malformedDio.httpClientAdapter = FakeHttpAdapter(
        (_) async => textResponse('html body'),
      );
      await expectLater(
        ApiClient(malformedDio, const AppConfig()).get('/health'),
        throwsA(
          isA<ApiException>().having(
            (ApiException error) => error.kind,
            'kind',
            ApiFailureKind.malformed,
          ),
        ),
      );

      final Dio badGatewayDio = Dio();
      badGatewayDio.httpClientAdapter = FakeHttpAdapter(
        (_) async => textResponse('<html>', statusCode: 502),
      );
      await expectLater(
        ApiClient(badGatewayDio, const AppConfig()).get('/health'),
        throwsA(
          isA<ApiException>().having(
            (ApiException error) => error.message,
            'message',
            'Máy chủ chưa phản hồi. Vui lòng thử lại.',
          ),
        ),
      );
    },
  );
}
