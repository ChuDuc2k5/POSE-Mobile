import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/app/app.dart';
import 'package:pose_mobile/app/dependencies.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';
import 'package:pose_mobile/features/auth/services/auth_api_service.dart';
import 'package:pose_mobile/features/auth/services/email_inbox_launcher.dart';
import 'package:pose_mobile/features/auth/services/facebook_auth_service.dart';
import 'package:pose_mobile/features/auth/services/google_auth_service.dart';
import 'package:pose_mobile/features/auth/services/session_storage.dart';
import 'package:pose_mobile/features/auth/views/sign_in_view.dart';
import 'package:pose_mobile/core/widgets/social_button.dart';

import '../../../support/test_doubles.dart';

void main() {
  testWidgets('starting social sign-in clears the email form error', (
    WidgetTester tester,
  ) async {
    final Completer<ResponseBody> googleResponse = Completer<ResponseBody>();
    final _Harness harness = _Harness((RequestOptions options) async {
      if (options.path.endsWith('/auth/mobile/signin')) {
        return jsonResponse(<String, String>{
          'message': 'Mật khẩu không đúng.',
        }, statusCode: 401);
      }
      if (options.path.endsWith('/auth/mobile/google')) {
        return googleResponse.future;
      }
      return jsonResponse(<String, String>{'message': 'ok'});
    });
    await _pump(tester, harness);
    await _openSignIn(tester);
    await _fillSignIn(tester, 'user@example.com', 'wrong-password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
    await tester.pumpAndSettle();
    expect(find.text('Mật khẩu không đúng.'), findsOneWidget);

    await tester.ensureVisible(find.byType(Checkbox).last);
    await tester.tap(find.byType(Checkbox).last);
    await tester.ensureVisible(find.byType(SocialButton).first);
    await tester.tap(find.text('Tiếp tục với Google'));
    await tester.pump();

    googleResponse.complete(
      jsonResponse(<String, String>{
        'message': 'Google tạm lỗi.',
      }, statusCode: 503),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mật khẩu không đúng.'), findsNothing);
    final List<TextField> fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();
    expect(fields[0].controller!.text, 'user@example.com');
    expect(fields[1].controller!.text, 'wrong-password');
  });

  testWidgets('social sign-in cannot start while email sign-in is pending', (
    WidgetTester tester,
  ) async {
    final Completer<ResponseBody> emailResponse = Completer<ResponseBody>();
    final _Harness harness = _Harness(
      (RequestOptions options) => emailResponse.future,
    );
    await _pump(tester, harness);
    await _openSignIn(tester);
    await tester.ensureVisible(find.byType(Checkbox).last);
    await tester.tap(find.byType(Checkbox).last);
    await _fillSignIn(tester, 'user@example.com', 'wrong-password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
    await tester.pump();

    for (final SocialButton button in tester.widgetList<SocialButton>(
      find.byType(SocialButton),
    )) {
      expect(button.disabled, isTrue);
    }
    await tester.ensureVisible(find.text('Tiếp tục với Google'));
    await tester.tap(find.text('Tiếp tục với Google'));
    await tester.pump();

    emailResponse.complete(
      jsonResponse(<String, String>{
        'message': 'Mật khẩu không đúng.',
      }, statusCode: 401),
    );
    await tester.pumpAndSettle();
    expect(
      harness.adapter.requests.map((RequestOptions request) => request.path),
      <String>['/auth/mobile/signin'],
    );
    expect(find.text('Mật khẩu không đúng.'), findsOneWidget);
  });

  testWidgets('submitting email clears a previous social form error', (
    WidgetTester tester,
  ) async {
    final _Harness harness = _Harness((RequestOptions options) async {
      if (options.path.endsWith('/auth/mobile/google')) {
        return jsonResponse(<String, String>{
          'message': 'Google tạm lỗi.',
        }, statusCode: 503);
      }
      if (options.path.endsWith('/auth/mobile/signin')) {
        return jsonResponse(<String, String>{
          'message': 'Mật khẩu không đúng.',
        }, statusCode: 401);
      }
      return jsonResponse(<String, String>{'message': 'ok'});
    });
    await _pump(tester, harness);
    await _openSignIn(tester);
    await tester.ensureVisible(find.byType(Checkbox).last);
    await tester.tap(find.byType(Checkbox).last);
    await tester.tap(find.text('Tiếp tục với Google'));
    await tester.pumpAndSettle();
    expect(find.text('Google tạm lỗi.'), findsOneWidget);

    await _fillSignIn(tester, 'user@example.com', 'wrong-password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
    await tester.pumpAndSettle();

    expect(find.text('Google tạm lỗi.'), findsNothing);
    expect(find.text('Mật khẩu không đúng.'), findsOneWidget);
    expect(find.text('user@example.com'), findsOneWidget);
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
    final GoogleAuthService google = GoogleAuthService(
      _GoogleProvider(),
      auth,
      const AppConfig(),
    );
    dependencies = AppDependencies(
      config: const AppConfig(),
      api: auth.client,
      auth: auth,
      sessions: sessions,
      google: google,
      facebook: FacebookAuthService(auth, _WebAuthenticator()),
      emailInbox: _InboxLauncher(),
    );
  }

  late final FakeHttpAdapter adapter;
  late final SessionController sessions;
  late final AppDependencies dependencies;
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
  }) async {
    return 'terava://auth-callback?code=code';
  }
}

class _InboxLauncher implements EmailInboxLauncher {
  @override
  Future<void> open() async {}
}
