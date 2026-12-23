import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/app/app.dart';
import 'package:pose_mobile/features/auth/models/role.dart';
import 'package:pose_mobile/features/home/views/user_home_view.dart';

import '../../../support/app_harness.dart';

enum LayoutState {
  welcome,
  signIn,
  signInErrors,
  signUp,
  signUpErrors,
  verify,
  forgot,
  forgotSuccess,
  verifying,
  success,
  facebookEmailRequired,
  blocked,
  admin,
  offline,
  userHome,
  salesHome,
}

void main() {
  testWidgets('every routed auth and home state is safe across the layout matrix', (
    WidgetTester tester,
  ) async {
    const List<Size> sizes = <Size>[
      Size(320, 568),
      Size(393, 852),
      Size(800, 1280),
    ];
    const List<double> scales = <double>[1, 1.3];
    const List<double> keyboards = <double>[0, 300];
    const List<LayoutState> states = <LayoutState>[
      LayoutState.welcome,
      LayoutState.signIn,
      LayoutState.signInErrors,
      LayoutState.signUp,
      LayoutState.signUpErrors,
      LayoutState.verify,
      LayoutState.forgot,
      LayoutState.forgotSuccess,
      LayoutState.verifying,
      LayoutState.success,
      LayoutState.facebookEmailRequired,
      LayoutState.blocked,
      LayoutState.admin,
      LayoutState.offline,
      LayoutState.userHome,
      LayoutState.salesHome,
    ];
    final List<String> failures = <String>[];

    for (final LayoutState state in states) {
      for (final Size size in sizes) {
        for (final double scale in scales) {
          for (final double keyboard in keyboards) {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            final AppHarness harness = _harnessFor(state);
            try {
              await harness.pump(tester);
              // Non-welcome states navigate away from the initial route. Clear
              // only that transient route's framework exception so it is not
              // misattributed to every destination state.
              if (state != LayoutState.welcome) {
                tester.takeException();
              }
              try {
                await _reach(tester, harness, state);
              } catch (error) {
                failures.add(
                  '$state reach at $size scale=$scale keyboard=$keyboard: $error',
                );
              }
              final Object? exception = tester.takeException();
              if (exception != null) {
                failures.add(
                  '$state at $size scale=$scale keyboard=$keyboard: $exception',
                );
              }
              try {
                await _checkGuidelines(tester, state);
              } catch (error) {
                failures.add(
                  '$state guidelines at $size scale=$scale keyboard=$keyboard: $error',
                );
              }
              try {
                await _checkMainControl(tester, state, keyboard > 0);
              } catch (error) {
                failures.add(
                  '$state control at $size scale=$scale keyboard=$keyboard: $error',
                );
              }
              final Object? controlException = tester.takeException();
              if (controlException != null) {
                failures.add(
                  '$state after control at $size scale=$scale keyboard=$keyboard: $controlException',
                );
              }
            } finally {
              harness.dispose();
            }
          }
        }
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}

AppHarness _harnessFor(LayoutState state) {
  if (state == LayoutState.userHome || state == LayoutState.salesHome) {
    final AppHarness harness = AppHarness();
    return harness;
  }
  if (state == LayoutState.offline) {
    return AppHarness(
      initialSession: storedSession(expiresAt: DateTime.utc(2020)),
      handler: (RequestOptions options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      },
    );
  }
  if (state == LayoutState.blocked) {
    return AppHarness(
      handler: (RequestOptions options) async => jsonResponse(<String, String>{
        'message': 'Tài khoản đã bị vô hiệu hóa hoặc phiên không còn hợp lệ.',
      }, statusCode: 403),
    );
  }
  if (state == LayoutState.admin) {
    return AppHarness(
      handler: (RequestOptions options) async => jsonResponse(<String, String>{
        'message': 'Tài khoản quản trị chỉ sử dụng trên web.',
      }, statusCode: 403),
    );
  }
  if (state == LayoutState.facebookEmailRequired) {
    return AppHarness(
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
  }
  if (state == LayoutState.forgotSuccess) {
    return AppHarness(
      handler: (RequestOptions options) async => jsonResponse(<String, String>{
        'message': 'Liên kết đặt lại đã được gửi.',
      }),
    );
  }
  if (state == LayoutState.verifying) {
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
    return harness;
  }
  if (state == LayoutState.verify) {
    return AppHarness(
      handler: (RequestOptions options) async =>
          jsonResponse(<String, String>{'message': 'Kiểm tra email.'}),
    );
  }
  return AppHarness(
    handler: (RequestOptions options) async {
      if (options.path.endsWith('/auth/mobile/google')) {
        return jsonResponse(sessionJson());
      }
      return jsonResponse(<String, String>{'message': 'ok'});
    },
  );
}

Future<void> _reach(
  WidgetTester tester,
  AppHarness harness,
  LayoutState state,
) async {
  switch (state) {
    case LayoutState.welcome:
      return;
    case LayoutState.userHome:
      await harness.storage.write(storedSession());
      await harness.sessions.restore();
      await tester.pumpWidget(
        TeravaApp(key: UniqueKey(), dependencies: harness.dependencies),
      );
      await _pumpLayout(tester);
    case LayoutState.salesHome:
      await harness.storage.write(storedSession(role: UserRole.sales));
      await harness.sessions.restore();
      await tester.pumpWidget(
        TeravaApp(key: UniqueKey(), dependencies: harness.dependencies),
      );
      await _pumpLayout(tester);
    case LayoutState.signIn:
    case LayoutState.signInErrors:
    case LayoutState.verifying:
    case LayoutState.success:
    case LayoutState.facebookEmailRequired:
    case LayoutState.blocked:
    case LayoutState.admin:
      await _tap(tester, find.widgetWithText(ElevatedButton, 'Đăng nhập'));
      await _pumpLayout(tester);
      if (state == LayoutState.signInErrors) {
        await _tap(tester, find.widgetWithText(ElevatedButton, 'Đăng nhập'));
        await tester.pump();
      }
      if (state == LayoutState.verifying || state == LayoutState.success) {
        await _tap(tester, find.byType(Checkbox).last);
        await _tap(tester, find.text('Tiếp tục với Google'));
        await tester.pump();
        if (state == LayoutState.verifying) {
          harness.googleProvider.authenticateCompleter!.complete(
            'google-id-token',
          );
          await tester.pump();
          await tester.pump();
          return;
        }
        await tester.pump();
      }
      if (state == LayoutState.facebookEmailRequired) {
        await _tap(tester, find.byType(Checkbox).last);
        await _tap(tester, find.text('Tiếp tục với Facebook'));
        await _pumpLayout(tester);
      }
      if (state == LayoutState.blocked || state == LayoutState.admin) {
        final Finder fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'user@example.com');
        await tester.enterText(fields.at(1), 'password');
        await _tap(tester, find.widgetWithText(ElevatedButton, 'Đăng nhập'));
        await _pumpLayout(tester);
      }
    case LayoutState.signUp:
      await _tap(tester, find.widgetWithText(OutlinedButton, 'Tạo tài khoản'));
      await _pumpLayout(tester);
    case LayoutState.signUpErrors:
      await _tap(tester, find.widgetWithText(OutlinedButton, 'Tạo tài khoản'));
      await _pumpLayout(tester);
      await _tap(tester, find.widgetWithText(ElevatedButton, 'Tạo tài khoản'));
      await tester.pump();
    case LayoutState.verify:
      await _submitSignUp(tester);
    case LayoutState.forgot:
    case LayoutState.forgotSuccess:
      await _tap(tester, find.widgetWithText(ElevatedButton, 'Đăng nhập'));
      await _pumpLayout(tester);
      await _tap(tester, find.text('Quên mật khẩu?').last);
      await _pumpLayout(tester);
      if (state == LayoutState.forgotSuccess) {
        await tester.enterText(
          find.byType(TextField).first,
          'user@example.com',
        );
        await _tap(
          tester,
          find.widgetWithText(ElevatedButton, 'Gửi liên kết đặt lại'),
        );
        await _pumpLayout(tester);
      }
    case LayoutState.offline:
      break;
  }
}

Future<void> _submitSignUp(WidgetTester tester) async {
  await _tap(tester, find.widgetWithText(OutlinedButton, 'Tạo tài khoản'));
  await _pumpLayout(tester);
  final Finder fields = find.byType(TextField);
  await tester.enterText(fields.at(0), 'Nguyễn Minh Anh');
  await tester.enterText(fields.at(1), 'user@example.com');
  await tester.enterText(fields.at(2), 'long-enough-password');
  await tester.enterText(fields.at(3), 'long-enough-password');
  await _tap(tester, find.byType(Checkbox).first);
  await tester.ensureVisible(
    find.widgetWithText(ElevatedButton, 'Tạo tài khoản'),
  );
  await _tap(tester, find.widgetWithText(ElevatedButton, 'Tạo tài khoản'));
  await _pumpLayout(tester);
}

Future<void> _pumpLayout(WidgetTester tester) async {
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  final Finder target = finder.first;
  // Let the caret scroll started by a focused field finish first.
  await tester.pump(const Duration(milliseconds: 400));
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target, warnIfMissed: false);
  await tester.pump();
}

Future<void> _checkGuidelines(WidgetTester tester, LayoutState state) async {
  if (state == LayoutState.signIn || state == LayoutState.signInErrors) {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  }
  if (state == LayoutState.signUp || state == LayoutState.signUpErrors) {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  }
  if (state == LayoutState.verify ||
      state == LayoutState.forgot ||
      state == LayoutState.forgotSuccess) {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  }
}

Future<void> _checkMainControl(
  WidgetTester tester,
  LayoutState state,
  bool keyboardOpen,
) async {
  if (state == LayoutState.userHome && keyboardOpen) {
    expect(find.text('Trang chủ'), findsNothing);
    expect(find.byType(UserHomeView), findsOneWidget);
    return;
  }
  final Finder? main = switch (state) {
    LayoutState.welcome => find.widgetWithText(ElevatedButton, 'Đăng nhập'),
    LayoutState.signIn || LayoutState.signInErrors => find.widgetWithText(
      ElevatedButton,
      'Đăng nhập',
    ),
    LayoutState.signUp || LayoutState.signUpErrors => find.widgetWithText(
      ElevatedButton,
      'Tạo tài khoản',
    ),
    LayoutState.verify => find.widgetWithText(
      ElevatedButton,
      'Mở ứng dụng email',
    ),
    LayoutState.forgot => find.widgetWithText(
      ElevatedButton,
      'Gửi liên kết đặt lại',
    ),
    LayoutState.forgotSuccess => find.widgetWithText(
      ElevatedButton,
      'Gửi lại liên kết',
    ),
    LayoutState.facebookEmailRequired => find.widgetWithText(
      ElevatedButton,
      'Thử lại với Facebook',
    ),
    LayoutState.blocked => find.widgetWithText(
      ElevatedButton,
      'Liên hệ hỗ trợ',
    ),
    LayoutState.admin => find.widgetWithText(
      ElevatedButton,
      'Quay lại đăng nhập',
    ),
    LayoutState.offline => find.widgetWithText(ElevatedButton, 'Thử lại'),
    LayoutState.userHome => find.text('Trang chủ'),
    LayoutState.salesHome => find.widgetWithText(OutlinedButton, 'Đăng xuất'),
    LayoutState.verifying || LayoutState.success => null,
  };
  if (main == null) {
    return;
  }
  expect(main, findsWidgets);
  final Finder target = main.first;
  await tester.ensureVisible(target);
  await tester.pump();
  expect(target.hitTestable(), findsOneWidget);
}
