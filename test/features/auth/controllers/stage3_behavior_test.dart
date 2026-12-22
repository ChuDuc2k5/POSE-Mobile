import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/theme/app_colors.dart';
import 'package:pose_mobile/core/theme/app_theme.dart';
import 'package:pose_mobile/features/auth/controllers/auth_state.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';
import 'package:pose_mobile/features/auth/controllers/sign_in_controller.dart';
import 'package:pose_mobile/features/auth/controllers/social_auth_controller.dart';
import 'package:pose_mobile/features/auth/controllers/verify_email_controller.dart';
import 'package:pose_mobile/features/auth/services/auth_api_service.dart';
import 'package:pose_mobile/features/auth/services/email_inbox_launcher.dart';
import 'package:pose_mobile/features/auth/services/facebook_auth_service.dart';
import 'package:pose_mobile/features/auth/services/google_auth_service.dart';
import 'package:pose_mobile/features/auth/services/session_storage.dart';
import 'package:pose_mobile/features/auth/views/sign_up_view.dart';

import '../../../support/test_doubles.dart';

void main() {
  test(
    'email sign-in exposes forbidden and network failures to the view model',
    () async {
      bool network = false;
      final FakeHttpAdapter adapter = FakeHttpAdapter((
        RequestOptions options,
      ) async {
        if (network) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }
        return jsonResponse(<String, String>{
          'message': 'disabled',
        }, statusCode: 403);
      });
      final SignInController controller = _signInController(adapter);

      expect(await controller.signIn('user@example.com', 'password'), isFalse);
      expect(controller.failure, isNotNull);
      expect(controller.formError, 'disabled');
      network = true;
      expect(await controller.signIn('user@example.com', 'password'), isFalse);
      expect(controller.formError, isNotEmpty);
    },
  );

  test(
    'social authentication exposes connecting then verifying stages',
    () async {
      final Completer<ResponseBody> response = Completer<ResponseBody>();
      final FakeHttpAdapter adapter = FakeHttpAdapter((
        RequestOptions options,
      ) async {
        if (options.path.endsWith('/auth/mobile/google')) {
          return response.future;
        }
        return jsonResponse(<String, String>{'message': 'ok'});
      });
      final AuthApiService api = AuthApiService(
        ApiClient(_dio(adapter), const AppConfig()),
      );
      final SocialAuthController controller = _socialController(
        api,
        GoogleAuthService(_GoogleProvider(), api, const AppConfig()),
      );
      controller.setTerms(true);

      final Future<bool> result = controller.signIn(AuthMethod.google);
      await Future<void>.delayed(Duration.zero);
      expect(controller.stage, AuthStage.verifying);
      response.complete(_sessionResponse());
      expect(await result, isTrue);
      expect(controller.completedMethod, AuthMethod.google);
    },
  );

  test(
    'social 429 disables only the failing provider for this visit',
    () async {
      final FakeHttpAdapter adapter = FakeHttpAdapter((
        RequestOptions options,
      ) async {
        if (options.path.endsWith('/auth/mobile/google')) {
          return jsonResponse(<String, String>{
            'message': 'slow',
          }, statusCode: 429);
        }
        return _sessionResponse();
      });
      final AuthApiService api = AuthApiService(
        ApiClient(_dio(adapter), const AppConfig()),
      );
      final SocialAuthController controller = _socialController(
        api,
        GoogleAuthService(_GoogleProvider(), api, const AppConfig()),
      );
      controller.setTerms(true);

      expect(await controller.signIn(AuthMethod.google), isFalse);
      expect(controller.isDisabled(AuthMethod.google), isTrue);
      expect(controller.isDisabled(AuthMethod.facebook), isFalse);
    },
  );

  test('social failure reset returns the same A2 or A3 form', () async {
    final FakeHttpAdapter adapter = FakeHttpAdapter((RequestOptions _) async {
      return jsonResponse(<String, String>{
        'message': 'unavailable',
      }, statusCode: 503);
    });
    final AuthApiService api = AuthApiService(
      ApiClient(_dio(adapter), const AppConfig()),
    );
    final SocialAuthController controller = _socialController(
      api,
      GoogleAuthService(_GoogleProvider(), api, const AppConfig()),
    );
    controller.setTerms(true);
    expect(await controller.signIn(AuthMethod.google), isFalse);
    expect(controller.formError, isNotNull);
    controller.reset();
    expect(controller.failure, isNull);
    expect(controller.formError, isNull);
    expect(controller.stage, AuthStage.idle);
  });

  testWidgets('password strength meter has the exact segment count and label', (
    WidgetTester tester,
  ) async {
    final TextEditingController password = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Column(
            children: <Widget>[
              TextField(controller: password),
              PasswordStrength(password: password),
            ],
          ),
        ),
      ),
    );
    const List<(String, int, String?)> cases = <(String, int, String?)>[
      ('', 0, null),
      ('abc', 1, 'Yếu'),
      ('abcdefghijkl', 1, 'Yếu'),
      ('Abcdefghijk1', 3, 'Khá mạnh'),
      ('Abcdefghij1!', 4, 'Mạnh'),
    ];
    for (final (String value, int expectedSegments, String? expectedLabel)
        in cases) {
      await tester.enterText(find.byType(TextField), value);
      await tester.pumpAndSettle();
      final List<Container> segments = tester
          .widgetList<Container>(
            find.descendant(
              of: find.byType(PasswordStrength),
              matching: find.byType(Container),
            ),
          )
          .where((Container item) => item.decoration is BoxDecoration)
          .toList();
      final int greenSegments = segments
          .where(
            (Container item) =>
                (item.decoration! as BoxDecoration).color == AppColors.success,
          )
          .length;
      expect(greenSegments, expectedSegments, reason: 'value=$value');
      if (expectedLabel == null) {
        expect(find.text('Nhập mật khẩu'), findsNothing);
        expect(find.text('Yếu'), findsNothing);
        expect(find.text('Trung bình'), findsNothing);
        expect(find.text('Mạnh'), findsNothing);
      } else {
        expect(find.text(expectedLabel), findsOneWidget);
      }
    }
    password.dispose();
  });

  test('open inbox clears an existing verify-email error', () async {
    final VerifyEmailController controller = VerifyEmailController(
      AuthApiService(
        ApiClient(
          _dio(
            FakeHttpAdapter(
              (_) async => jsonResponse(<String, String>{'message': 'ok'}),
            ),
          ),
          const AppConfig(),
        ),
      ),
      _InboxFake(),
    );
    controller.start('user@example.com');
    controller.error = 'keep this error';
    await controller.openInbox();

    expect(controller.error, isNull);
    controller.dispose();
  });
}

SignInController _signInController(FakeHttpAdapter adapter) {
  final AuthApiService api = AuthApiService(
    ApiClient(_dio(adapter), const AppConfig()),
  );
  return SignInController(
    api,
    SessionController(
      SessionStorage(MemorySecureStore()),
      api: api,
      googleSignOut: () async {},
    ),
  );
}

SocialAuthController _socialController(
  AuthApiService api,
  GoogleAuthService google,
) {
  return SocialAuthController(
    SessionController(
      SessionStorage(MemorySecureStore()),
      api: api,
      googleSignOut: () async {},
    ),
    google,
    FacebookAuthService(api, _WebAuthenticator()),
    successDelay: Duration.zero,
  );
}

Dio _dio(FakeHttpAdapter adapter) {
  return Dio()..httpClientAdapter = adapter;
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

class _GoogleProvider implements GoogleIdentityProvider {
  @override
  Future<void> initialize(String serverClientId) async {}

  @override
  Future<String?> authenticate() async => 'id-token';

  @override
  Future<void> signOut() async {}
}

class _InboxFake implements EmailInboxLauncher {
  @override
  Future<void> open() async {}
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
