import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/auth/views/sign_in_view.dart';
import 'package:pose_mobile/features/auth/views/widgets/auth_alert.dart';
import 'package:pose_mobile/features/auth/views/widgets/auth_page.dart';
import 'package:pose_mobile/features/auth/views/widgets/status_screen.dart';
import 'package:pose_mobile/features/shell/views/user_shell.dart';

import '../../../support/app_harness.dart';

void main() {
  for (final String route in <String>['sign-in', 'sign-up']) {
    for (final String provider in <String>['Google', 'Facebook']) {
      testWidgets(
        '$provider succeeds from $route with the exact request contract',
        (WidgetTester tester) async {
          final AppHarness harness = AppHarness(
            handler: (RequestOptions options) async {
              if (options.path.endsWith('/facebook-start')) {
                return jsonResponse(<String, String>{
                  'url': 'https://facebook.example/authorize',
                });
              }
              if (options.path.endsWith(
                '/auth/mobile/$provider'.toLowerCase(),
              )) {
                return jsonResponse(sessionJson());
              }
              return jsonResponse(<String, String>{'message': 'ok'});
            },
          );
          addTearDown(harness.dispose);
          await harness.pump(tester);
          await _openRoute(tester, route);
          await _acceptSocialTerms(tester);
          await _tapProvider(tester, provider);
          await tester.pump(const Duration(seconds: 1));
          await tester.pumpAndSettle();

          expect(find.byType(UserShell), findsOneWidget);
          final RequestOptions request = harness.adapter.requests.singleWhere(
            (RequestOptions value) => value.path.endsWith(
              provider == 'Google'
                  ? '/auth/mobile/google'
                  : '/auth/mobile/facebook',
            ),
          );
          if (provider == 'Google') {
            expect(request.data, <String, dynamic>{
              'idToken': 'google-id-token',
              'acceptTerms': true,
            });
          } else {
            expect(request.data, isA<Map<String, dynamic>>());
            expect(request.data['code'], 'facebook-code');
            expect(request.data['codeVerifier'], isA<String>());
            final RequestOptions start = harness.adapter.requests.singleWhere(
              (RequestOptions value) => value.path.endsWith('/facebook-start'),
            );
            expect(start.data, isA<Map<String, dynamic>>());
            expect(start.data['codeChallenge'], isA<String>());
            expect(start.data['acceptTerms'], true);
          }
        },
      );
    }
  }

  for (final String provider in <String>['Google', 'Facebook']) {
    testWidgets(
      '$provider cancellation shows a snackbar and keeps the form usable',
      (WidgetTester tester) async {
        final AppHarness harness = AppHarness(
          handler: (RequestOptions options) async {
            if (options.path.endsWith('/facebook-start')) {
              return jsonResponse(<String, String>{
                'url': 'https://facebook.example',
              });
            }
            return jsonResponse(<String, String>{'message': 'ok'});
          },
        );
        if (provider == 'Google') {
          harness.googleProvider.authenticateError =
              const GoogleSignInException(
                code: GoogleSignInExceptionCode.canceled,
                description: 'cancelled',
              );
        } else {
          harness.webAuthenticator.callback =
              'terava://auth-callback?error=access_denied';
        }
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await _openRoute(tester, 'sign-in');
        await _acceptSocialTerms(tester);
        await _tapProvider(tester, provider);
        await tester.pumpAndSettle();

        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.byType(AuthAlert), findsNothing);
        expect(
          find.widgetWithText(ElevatedButton, 'Đăng nhập'),
          findsOneWidget,
        );
        expect(
          tester
              .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Đăng nhập'),
              )
              .onPressed,
          isNotNull,
        );
      },
    );
  }

  for (final int status in <int>[401, 503]) {
    for (final String provider in <String>['Google', 'Facebook']) {
      testWidgets('$provider $status preserves the server text as an alert', (
        WidgetTester tester,
      ) async {
        const String serverText = 'Máy chủ xác thực đang bận.';
        final AppHarness harness = AppHarness(
          handler: (RequestOptions options) async {
            if (options.path.endsWith('/facebook-start')) {
              return jsonResponse(<String, String>{
                'url': 'https://facebook.example',
              });
            }
            return jsonResponse(<String, String>{
              'message': serverText,
            }, statusCode: status);
          },
        );
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await _openRoute(tester, 'sign-in');
        await _acceptSocialTerms(tester);
        await _tapProvider(tester, provider);
        await tester.pumpAndSettle();

        expect(find.text(serverText), findsOneWidget);
        expect(find.byType(AuthAlert), findsOneWidget);
      });
    }
  }

  for (final String failingProvider in <String>['Google', 'Facebook']) {
    testWidgets(
      '429 disables only $failingProvider and leaves alternatives enabled',
      (WidgetTester tester) async {
        final AppHarness harness = AppHarness(
          handler: (RequestOptions options) async {
            if (options.path.endsWith('/facebook-start')) {
              return jsonResponse(<String, String>{
                'url': 'https://facebook.example',
              });
            }
            if (options.path.endsWith(
              failingProvider == 'Google'
                  ? '/auth/mobile/google'
                  : '/auth/mobile/facebook',
            )) {
              return jsonResponse(<String, String>{
                'message': 'Quá nhiều lần thử.',
              }, statusCode: 429);
            }
            return jsonResponse(<String, String>{'message': 'ok'});
          },
        );
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await _openRoute(tester, 'sign-in');
        await _acceptSocialTerms(tester);
        await _tapProvider(tester, failingProvider);
        await tester.pumpAndSettle();

        final String other = failingProvider == 'Google'
            ? 'Facebook'
            : 'Google';
        final OutlinedButton disabled = tester.widget<OutlinedButton>(
          find.widgetWithText(OutlinedButton, 'Tiếp tục với $failingProvider'),
        );
        final OutlinedButton enabled = tester.widget<OutlinedButton>(
          find.widgetWithText(OutlinedButton, 'Tiếp tục với $other'),
        );
        expect(disabled.onPressed, isNull);
        expect(enabled.onPressed, isNotNull);
        expect(
          tester
              .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Đăng nhập'),
              )
              .onPressed,
          isNotNull,
        );
      },
    );
  }

  for (final String provider in <String>['Google', 'Facebook']) {
    testWidgets(
      '$provider 403 disabled offers another account and a usable form',
      (WidgetTester tester) async {
        final AppHarness harness = AppHarness(
          handler: (RequestOptions options) async {
            if (options.path.endsWith('/facebook-start')) {
              return jsonResponse(<String, String>{
                'url': 'https://facebook.example',
              });
            }
            return jsonResponse(<String, String>{
              'message':
                  'Tài khoản đã bị vô hiệu hóa hoặc phiên không còn hợp lệ.',
            }, statusCode: 403);
          },
        );
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await _openRoute(tester, 'sign-in');
        await _acceptSocialTerms(tester);
        await _tapProvider(tester, provider);
        await tester.pumpAndSettle();

        expect(find.text('Không thể truy cập tài khoản'), findsOneWidget);
        expect(find.text('Đăng nhập tài khoản khác'), findsOneWidget);
        await tester.tap(
          find.widgetWithText(OutlinedButton, 'Đăng nhập tài khoản khác'),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SignInView), findsOneWidget);
        expect(find.byType(TextField), findsNWidgets(2));
      },
    );

    testWidgets('$provider 403 admin returns to the usable sign-in form', (
      WidgetTester tester,
    ) async {
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) async {
          if (options.path.endsWith('/facebook-start')) {
            return jsonResponse(<String, String>{
              'url': 'https://facebook.example',
            });
          }
          return jsonResponse(<String, String>{
            'message': 'Tài khoản quản trị chỉ sử dụng trên web.',
          }, statusCode: 403);
        },
      );
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await _openRoute(tester, 'sign-in');
      await _acceptSocialTerms(tester);
      await _tapProvider(tester, provider);
      await tester.pumpAndSettle();

      expect(find.text('Vui lòng dùng bản web'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(ElevatedButton, 'Quay lại đăng nhập'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SignInView), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(2));
    });
  }

  testWidgets('Facebook access_denied is cancellation, not an alert', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.path.endsWith('/facebook-start')) {
          return jsonResponse(<String, String>{
            'url': 'https://facebook.example',
          });
        }
        return jsonResponse(<String, String>{'message': 'unexpected'});
      },
    );
    harness.webAuthenticator.callback =
        'terava://auth-callback?error=access_denied';
    addTearDown(harness.dispose);
    await harness.pump(tester);
    await _openRoute(tester, 'sign-in');
    await _acceptSocialTerms(tester);
    await _tapProvider(tester, 'Facebook');
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byType(AuthAlert), findsNothing);
    expect(
      harness.adapter.requests.where(
        (RequestOptions value) => value.path.endsWith('/auth/mobile/facebook'),
      ),
      isEmpty,
    );
  });

  testWidgets('Facebook email-required 422 exposes all three alternatives', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.path.endsWith('/facebook-start')) {
          return jsonResponse(<String, String>{
            'url': 'https://facebook.example',
          });
        }
        return jsonResponse(<String, dynamic>{
          'code': 'FACEBOOK_EMAIL_REQUIRED',
          'message': 'Email Facebook là bắt buộc.',
        }, statusCode: 422);
      },
    );
    addTearDown(harness.dispose);
    await harness.pump(tester);
    await _openRoute(tester, 'sign-in');
    await _acceptSocialTerms(tester);
    await _tapProvider(tester, 'Facebook');
    await tester.pumpAndSettle();

    expect(find.text('Chưa lấy được email từ Facebook'), findsOneWidget);
    expect(find.text('Thử lại với Facebook'), findsOneWidget);
    expect(find.text('Đăng ký bằng email'), findsOneWidget);
    expect(find.text('Tiếp tục với Google'), findsOneWidget);
  });

  testWidgets(
    'Facebook rejects a foreign callback host with the exact malformed alert',
    (WidgetTester tester) async {
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) async {
          if (options.path.endsWith('/facebook-start')) {
            return jsonResponse(<String, String>{
              'url': 'https://facebook.example',
            });
          }
          return jsonResponse(sessionJson());
        },
      );
      harness.webAuthenticator.callback = 'terava://evil.example?code=code';
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await _openRoute(tester, 'sign-in');
      await _acceptSocialTerms(tester);
      await _tapProvider(tester, 'Facebook');
      await tester.pumpAndSettle();

      expect(find.text('Dữ liệu từ máy chủ không hợp lệ.'), findsOneWidget);
      expect(
        harness.adapter.requests.where(
          (RequestOptions value) =>
              value.path.endsWith('/auth/mobile/facebook'),
        ),
        isEmpty,
      );
    },
  );

  testWidgets('social flow shows connecting and then verifying screens', (
    WidgetTester tester,
  ) async {
    final Completer<ResponseBody> backend = Completer<ResponseBody>();
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.path.endsWith('/auth/mobile/google')) {
          return backend.future;
        }
        return jsonResponse(<String, String>{'message': 'ok'});
      },
    );
    harness.googleProvider.authenticateCompleter = Completer<String?>();
    addTearDown(harness.dispose);
    await harness.pump(tester);
    await _openRoute(tester, 'sign-in');
    await _acceptSocialTerms(tester);
    await _tapProvider(tester, 'Google');
    await tester.pump();
    expect(find.text('Đang kết nối Google...'), findsOneWidget);
    expect(find.byType(AuthPage), findsOneWidget);

    harness.googleProvider.authenticateCompleter!.complete('google-id-token');
    await tester.pump();
    await tester.pump();
    expect(find.text('Đang đăng nhập bằng Google…'), findsOneWidget);
    expect(find.byType(SocialProcessingScreen), findsOneWidget);

    backend.complete(jsonResponse(sessionJson()));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(UserShell), findsOneWidget);
  });
}

Future<void> _openRoute(WidgetTester tester, String route) async {
  if (route == 'sign-in') {
    await tester.tap(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
  } else {
    await tester.tap(find.widgetWithText(OutlinedButton, 'Tạo tài khoản'));
  }
  await tester.pumpAndSettle();
}

Future<void> _acceptSocialTerms(WidgetTester tester) async {
  final Finder checkboxes = find.byType(Checkbox);
  await tester.ensureVisible(checkboxes.last);
  await tester.tap(checkboxes.last);
  await tester.pump();
}

Future<void> _tapProvider(WidgetTester tester, String provider) async {
  final Finder button = find.text('Tiếp tục với $provider');
  await tester.ensureVisible(button);
  await tester.tap(button);
}
