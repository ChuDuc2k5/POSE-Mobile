import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/auth/views/account_blocked_view.dart';
import 'package:pose_mobile/features/auth/views/admin_on_web_view.dart';
import 'package:pose_mobile/features/auth/views/forgot_password_view.dart';
import 'package:pose_mobile/features/auth/views/sign_in_view.dart';
import 'package:pose_mobile/features/auth/views/sign_up_view.dart';
import 'package:pose_mobile/features/auth/views/verify_email_view.dart';
import 'package:pose_mobile/features/auth/views/welcome_view.dart';

import '../../../support/app_harness.dart';

void main() {
  testWidgets('back from sign-in and sign-up returns to welcome', (
    WidgetTester tester,
  ) async {
    await _open(tester, AppHarness());
    for (final (String button, Type view) in <(String, Type)>[
      ('Đăng nhập', SignInView),
      ('Tạo tài khoản', SignUpView),
    ]) {
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      expect(find.byType(view), findsOneWidget);
      expect(await _systemBack(tester), isTrue);
      expect(find.byType(WelcomeView), findsOneWidget);
    }
  });

  testWidgets('back on welcome leaves the app', (WidgetTester tester) async {
    await _open(tester, AppHarness());
    expect(await _systemBack(tester), isFalse);
  });

  testWidgets('back from forgot-password returns to sign-in', (
    WidgetTester tester,
  ) async {
    await _open(tester, AppHarness());
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quên mật khẩu?'));
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPasswordView), findsOneWidget);
    expect(await _systemBack(tester), isTrue);
    expect(find.byType(SignInView), findsOneWidget);
  });

  testWidgets('back from verify-email returns to sign-in', (
    WidgetTester tester,
  ) async {
    await _open(tester, AppHarness());
    await tester.tap(find.text('Tạo tài khoản'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Minh Anh');
    await tester.enterText(find.byType(TextField).at(1), 'user@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'Abcdefghij1!');
    await tester.enterText(find.byType(TextField).at(3), 'Abcdefghij1!');
    await tester.ensureVisible(find.byType(Checkbox).first);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    await tester.ensureVisible(find.byType(ElevatedButton));
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();
    expect(find.byType(VerifyEmailView), findsOneWidget);
    expect(await _systemBack(tester), isTrue);
    expect(find.byType(SignInView), findsOneWidget);
  });

  testWidgets('back is ignored while signing in', (WidgetTester tester) async {
    final Completer<ResponseBody> response = Completer<ResponseBody>();
    await _open(tester, AppHarness(handler: (_) => response.future));
    await _submitSignIn(tester);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Đang xử lý…'), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(SignInView), findsOneWidget);
    expect(find.byType(WelcomeView), findsNothing);
    response.complete(
      jsonResponse(<String, String>{'message': 'no'}, statusCode: 401),
    );
    await tester.pumpAndSettle();
  });

  for (final (String name, String message, Type view)
      in <(String, String, Type)>[
        (
          'blocked',
          'Tài khoản đã bị vô hiệu hóa hoặc phiên không còn hợp lệ.',
          AccountBlockedView,
        ),
        ('admin', 'Tài khoản quản trị chỉ sử dụng trên web.', AdminOnWebView),
      ]) {
    testWidgets('back from the $name screen returns to the form', (
      WidgetTester tester,
    ) async {
      await _open(
        tester,
        AppHarness(
          handler: (_) async => jsonResponse(<String, String>{
            'message': message,
          }, statusCode: 403),
        ),
      );
      await _submitSignIn(tester);
      await tester.pumpAndSettle();
      expect(find.byType(view), findsOneWidget);
      expect(await _systemBack(tester), isTrue);
      expect(find.byType(view), findsNothing);
      expect(find.byType(TextField), findsNWidgets(2));
    });
  }
}

Future<void> _open(WidgetTester tester, AppHarness harness) async {
  addTearDown(harness.dispose);
  await harness.pump(tester);
  await tester.pumpAndSettle();
  expect(find.byType(WelcomeView), findsOneWidget);
}

Future<void> _submitSignIn(WidgetTester tester) async {
  await tester.tap(find.text('Đăng nhập'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).at(0), 'user@example.com');
  await tester.enterText(find.byType(TextField).at(1), 'secret-password');
  await tester.tap(find.byType(ElevatedButton));
}

Future<bool> _systemBack(WidgetTester tester) async {
  final bool handled = await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  return handled;
}
