import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/app/app.dart';
import 'package:pose_mobile/app/dependencies.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/auth/services/auth_api_service.dart';
import 'package:pose_mobile/features/auth/services/email_inbox_launcher.dart';
import 'package:pose_mobile/features/auth/services/facebook_auth_service.dart';
import 'package:pose_mobile/features/auth/services/google_auth_service.dart';
import 'package:pose_mobile/features/auth/services/session_storage.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';
import 'package:pose_mobile/features/auth/views/sign_in_view.dart';
import 'package:pose_mobile/features/auth/views/verify_email_view.dart';
import 'package:pose_mobile/features/home/views/home_view.dart';
import 'package:pose_mobile/features/shell/views/user_shell.dart';
import 'package:pose_mobile/core/widgets/social_button.dart';
import 'package:pose_mobile/features/account/views/account_view.dart';

import '../../../support/test_doubles.dart';

void main() {
  testWidgets('real sign-in reaches the role home', (
    WidgetTester tester,
  ) async {
    final _Harness harness = _Harness((RequestOptions options) async {
      if (options.path.endsWith('/auth/mobile/signin')) {
        return jsonResponse(_sessionJson(role: 'User'));
      }
      return jsonResponse(<String, String>{'message': 'Đã đăng xuất.'});
    });
    await _pump(tester, harness);

    await _openSignIn(tester);
    await _fillSignIn(tester, 'user@example.com', 'password');
    await tester.tap(find.text('Đăng nhập').last);
    await tester.pumpAndSettle();

    expect(find.byType(UserShell), findsOneWidget);
    await tester.tap(find.text('Tài khoản'));
    await tester.pumpAndSettle();
    expect(find.text('Minh Anh'), findsOneWidget);
    expect(find.byType(AccountView), findsOneWidget);
    expect(find.text('user@example.com'), findsOneWidget);
  });

  testWidgets('real Sales sign-in reaches the Sales home', (
    WidgetTester tester,
  ) async {
    final _Harness harness = _Harness((RequestOptions options) async {
      if (options.path.endsWith('/auth/mobile/signin')) {
        return jsonResponse(_sessionJson(role: 'Sales'));
      }
      return jsonResponse(<String, String>{'message': 'Đã đăng xuất.'});
    });
    await _pump(tester, harness);

    await _openSignIn(tester);
    await _fillSignIn(tester, 'sales@example.com', 'password');
    await tester.tap(find.text('Đăng nhập').last);
    await tester.pumpAndSettle();

    expect(find.byType(HomeView), findsOneWidget);
    expect(find.text('Nhân viên Sales'), findsOneWidget);
  });

  testWidgets('wrong password keeps the form and server alert', (
    WidgetTester tester,
  ) async {
    final _Harness harness = _Harness((RequestOptions options) async {
      if (options.path.endsWith('/auth/mobile/signin')) {
        return jsonResponse(<String, String>{
          'message': 'Mật khẩu không đúng.',
        }, statusCode: 401);
      }
      return jsonResponse(<String, String>{'message': 'Đã đăng xuất.'});
    });
    await _pump(tester, harness);

    await _openSignIn(tester);
    await _fillSignIn(tester, 'user@example.com', 'wrong-password');
    await tester.tap(find.text('Đăng nhập').last);
    await tester.pumpAndSettle();

    expect(find.text('Mật khẩu không đúng.'), findsOneWidget);
    expect(find.text('user@example.com'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    final ElevatedButton button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Đăng nhập'),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('social sign-in requires terms and sends no request', (
    WidgetTester tester,
  ) async {
    final _Harness harness = _Harness((RequestOptions options) async {
      return jsonResponse(_sessionJson(role: 'User'));
    });
    await _pump(tester, harness);
    await _openSignIn(tester);
    await tester.ensureVisible(find.byType(SocialButton).first);
    await tester.tap(find.text('Tiếp tục với Google'));
    await tester.pumpAndSettle();

    expect(
      find.text('Vui lòng đồng ý điều khoản trước khi tiếp tục.'),
      findsOneWidget,
    );
    expect(harness.adapter.requests, isEmpty);
  });

  testWidgets('Google sign-in from A3 reaches the signed-in home', (
    WidgetTester tester,
  ) async {
    final _Harness harness = _Harness((RequestOptions options) async {
      if (options.path.endsWith('/auth/mobile/google')) {
        return jsonResponse(_sessionJson(role: 'User'));
      }
      return jsonResponse(<String, String>{'message': 'Đã đăng xuất.'});
    });
    await _pump(tester, harness);
    await tester.tap(find.text('Tạo tài khoản'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Checkbox).last);
    await tester.tap(find.byType(Checkbox).last);
    final Finder googleButton = find.text('Tiếp tục với Google');
    await tester.ensureVisible(googleButton);
    await tester.tap(googleButton);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.byType(UserShell), findsOneWidget);
  });

  testWidgets('sign-up sends the exact body and opens A4', (
    WidgetTester tester,
  ) async {
    final _Harness harness = _Harness((RequestOptions options) async {
      if (options.path.endsWith('/auth/signup')) {
        return jsonResponse(<String, String>{'message': 'Kiểm tra email.'});
      }
      return jsonResponse(<String, String>{'message': 'Đã đăng xuất.'});
    });
    await _pump(tester, harness);
    await tester.tap(find.text('Tạo tài khoản'));
    await tester.pumpAndSettle();

    final Finder fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Nguyễn Minh Anh');
    await tester.enterText(fields.at(1), ' User@example.com ');
    await tester.enterText(fields.at(2), 'long-enough-password');
    await tester.enterText(fields.at(3), 'long-enough-password');
    await tester.ensureVisible(find.byType(Checkbox).first);
    await tester.tap(find.byType(Checkbox).first);
    final Finder createButton = find.widgetWithText(
      ElevatedButton,
      'Tạo tài khoản',
    );
    await tester.ensureVisible(createButton);
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    expect(find.byType(VerifyEmailView), findsOneWidget);
    final RequestOptions request = harness.adapter.requests.singleWhere(
      (RequestOptions value) => value.path.endsWith('/auth/signup'),
    );
    expect(request.data, <String, dynamic>{
      'name': 'Nguyễn Minh Anh',
      'email': 'user@example.com',
      'password': 'long-enough-password',
      'confirmPassword': 'long-enough-password',
      'acceptTerms': true,
    });
  });

  testWidgets('forgot password renders the 429 server message', (
    WidgetTester tester,
  ) async {
    final _Harness harness = _Harness((RequestOptions options) async {
      if (options.path.endsWith('/auth/forgot-password')) {
        return jsonResponse(<String, String>{
          'message': 'Thử lại sau.',
        }, statusCode: 429);
      }
      return jsonResponse(<String, String>{'message': 'Đã đăng xuất.'});
    });
    await _pump(tester, harness);
    await _openSignIn(tester);
    await tester.tap(find.text('Quên mật khẩu?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'user@example.com');
    await tester.tap(
      find.widgetWithText(ElevatedButton, 'Gửi liên kết đặt lại'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Thử lại sau.'), findsOneWidget);
  });
  testWidgets('Facebook sign-in from A2 reaches the signed-in home', (
    WidgetTester tester,
  ) async {
    final _Harness harness = _Harness((RequestOptions options) async {
      if (options.path.endsWith('/auth/mobile/facebook')) {
        return jsonResponse(_sessionJson(role: 'User'));
      }
      if (options.path.endsWith('/auth/mobile/facebook-start')) {
        return jsonResponse(<String, String>{'url': 'https://facebook.test'});
      }
      return jsonResponse(<String, String>{'message': 'ok'});
    });
    await _pump(tester, harness);
    await _openSignIn(tester);
    await tester.ensureVisible(find.byType(Checkbox).last);
    await tester.tap(find.byType(Checkbox).last);
    await tester.ensureVisible(find.byType(SocialButton).last);
    await tester.tap(find.byType(SocialButton).last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(UserShell), findsOneWidget);
  });

  testWidgets('Facebook sign-in from A3 reaches the signed-in home', (
    WidgetTester tester,
  ) async {
    final _Harness harness = _Harness((RequestOptions options) async {
      if (options.path.endsWith('/auth/mobile/facebook')) {
        return jsonResponse(_sessionJson(role: 'User'));
      }
      if (options.path.endsWith('/auth/mobile/facebook-start')) {
        return jsonResponse(<String, String>{'url': 'https://facebook.test'});
      }
      return jsonResponse(<String, String>{'message': 'ok'});
    });
    await _pump(tester, harness);
    await tester.tap(find.byType(OutlinedButton).first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Checkbox).last);
    await tester.tap(find.byType(Checkbox).last);
    await tester.ensureVisible(find.byType(SocialButton).last);
    await tester.tap(find.byType(SocialButton).last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(UserShell), findsOneWidget);
  });

  testWidgets('sign-out from home sends the token and returns to Welcome', (
    WidgetTester tester,
  ) async {
    final _Harness harness = _Harness((RequestOptions options) async {
      if (options.path.endsWith('/auth/mobile/signin')) {
        return jsonResponse(_sessionJson(role: 'User'));
      }
      return jsonResponse(<String, String>{'message': 'ok'});
    });
    await _pump(tester, harness);
    await _openSignIn(tester);
    await _fillSignIn(tester, 'user@example.com', 'password');
    await tester.tap(find.byType(ElevatedButton).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tài khoản'));
    await tester.pumpAndSettle();
    final Finder signOut = find.byType(OutlinedButton).last;
    await tester.ensureVisible(signOut);
    await tester.tap(signOut);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('sign-out-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('TERAVA'), findsOneWidget);
    final RequestOptions request = harness.adapter.requests.singleWhere(
      (RequestOptions value) => value.path.endsWith('/auth/mobile/signout'),
    );
    expect(request.headers['Authorization'], 'Bearer access-token');
    expect(harness.sessions.session, isNull);
  });
}

Future<void> _pump(WidgetTester tester, _Harness harness) async {
  unawaited(harness.sessions.restore());
  await tester.pumpWidget(TeravaApp(dependencies: harness.dependencies));
  await tester.pumpAndSettle();
}

Future<void> _openSignIn(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
  await tester.pumpAndSettle();
  expect(find.byType(SignInView), findsOneWidget);
}

Future<void> _fillSignIn(
  WidgetTester tester,
  String email,
  String password,
) async {
  final Finder fields = find.byType(TextField);
  await tester.enterText(fields.at(0), email);
  await tester.enterText(fields.at(1), password);
}

Map<String, dynamic> _sessionJson({required String role}) {
  return <String, dynamic>{
    'accessToken': 'access-token',
    'refreshToken': 'refresh-token',
    'expiresIn': 3600,
    'role': role,
    'user': <String, String>{
      'id': '1',
      'email': 'user@example.com',
      'name': 'Minh Anh',
    },
  };
}

class _Harness {
  _Harness(Future<ResponseBody> Function(RequestOptions) handler) {
    adapter = FakeHttpAdapter(handler);
    final Dio dio = Dio()..httpClientAdapter = adapter;
    final AuthApiService auth = AuthApiService(
      ApiClient(dio, const AppConfig()),
    );
    sessions = SessionController(
      SessionStorage(MemorySecureStore()),
      api: auth,
      googleSignOut: () async {},
    );
    dependencies = _makeDependencies(adapter, sessions);
  }

  late final FakeHttpAdapter adapter;
  late final SessionController sessions;
  late final AppDependencies dependencies;
}

AppDependencies _makeDependencies(
  FakeHttpAdapter adapter,
  SessionController sessions,
) {
  final Dio dio = Dio()..httpClientAdapter = adapter;
  final AuthApiService auth = AuthApiService(ApiClient(dio, const AppConfig()));
  final GoogleAuthService google = GoogleAuthService(
    _GoogleProvider(),
    auth,
    const AppConfig(),
  );
  return AppDependencies(
    config: const AppConfig(),
    api: auth.client,
    auth: auth,
    sessions: sessions,
    google: google,
    facebook: FacebookAuthService(auth, _WebAuthenticator()),
    emailInbox: _InboxLauncher(),
  );
}

class _InboxLauncher implements EmailInboxLauncher {
  @override
  Future<void> open() async {}
}

class _GoogleProvider implements GoogleIdentityProvider {
  @override
  Future<void> initialize(String serverClientId) async {}

  @override
  Future<String?> authenticate() async => 'id-token';

  @override
  Future<void> signOut() async {}
}

class _WebAuthenticator implements WebAuthenticator {
  @override
  Future<String> authenticate({
    required String url,
    required String callbackUrlScheme,
  }) async => 'terava://auth-callback?code=code';
}
