import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/auth/views/forgot_password_view.dart';
import 'package:pose_mobile/features/auth/views/sign_in_view.dart';
import 'package:pose_mobile/features/auth/views/verify_email_view.dart';

import '../../../support/app_harness.dart';

void main() {
  testWidgets('email sign-in 403 disabled renders the blocked status screen', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async => jsonResponse(<String, String>{
        'message': 'Tài khoản đã bị vô hiệu hóa hoặc phiên không còn hợp lệ.',
      }, statusCode: 403),
    );
    addTearDown(harness.dispose);
    await harness.pump(tester);
    await _openSignIn(tester);
    await _fillSignIn(tester);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
    await tester.pumpAndSettle();

    expect(find.text('Không thể truy cập tài khoản'), findsOneWidget);
    expect(find.text('Liên hệ hỗ trợ'), findsOneWidget);
    expect(find.text('Đăng nhập tài khoản khác'), findsOneWidget);
  });

  testWidgets('email sign-in 403 admin renders the web-only screen', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async => jsonResponse(<String, String>{
        'message': 'Tài khoản quản trị chỉ sử dụng trên web.',
      }, statusCode: 403),
    );
    addTearDown(harness.dispose);
    await harness.pump(tester);
    await _openSignIn(tester);
    await _fillSignIn(tester);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
    await tester.pumpAndSettle();

    expect(find.text('Vui lòng dùng bản web'), findsOneWidget);
    expect(find.text('Quay lại đăng nhập'), findsOneWidget);
  });

  testWidgets('email sign-in offline keeps the exact network alert and form', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      },
    );
    addTearDown(harness.dispose);
    await harness.pump(tester);
    await _openSignIn(tester);
    await _fillSignIn(tester);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
    await tester.pumpAndSettle();

    expect(
      find.text('Không có kết nối mạng. Vui lòng kiểm tra và thử lại.'),
      findsOneWidget,
    );
    expect(find.byType(SignInView), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
  });

  testWidgets(
    'sign-up shows every field error together, then clears field errors on corrected resubmit',
    (WidgetTester tester) async {
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) async {
          if (options.path.endsWith('/auth/signup')) {
            return jsonResponse(<String, String>{
              'message': 'Email đã tồn tại.',
            }, statusCode: 400);
          }
          return jsonResponse(<String, String>{'message': 'ok'});
        },
      );
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Tạo tài khoản'));
      await tester.pumpAndSettle();
      final Finder initialFields = find.byType(TextField);
      await tester.enterText(initialFields.at(2), 'short');
      await tester.enterText(initialFields.at(3), 'mismatch');
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Tạo tài khoản'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Tạo tài khoản'));
      await tester.pump();

      for (final String message in <String>[
        'Tên hiển thị cần từ 2 đến 80 ký tự.',
        'Vui lòng nhập địa chỉ email hợp lệ.',
        'Mật khẩu cần ít nhất 12 ký tự.',
        'Mật khẩu xác nhận chưa khớp.',
        'Bạn cần chấp thuận điều khoản để tạo tài khoản.',
      ]) {
        expect(find.text(message), findsOneWidget);
      }

      final Finder fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Nguyễn Minh Anh');
      await tester.enterText(fields.at(1), ' User@example.com ');
      await tester.enterText(fields.at(2), 'long-enough-password');
      await tester.enterText(fields.at(3), 'long-enough-password');
      await tester.ensureVisible(find.byType(Checkbox).first);
      await tester.tap(find.byType(Checkbox).first);
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Tạo tài khoản'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Tạo tài khoản'));
      await tester.pumpAndSettle();

      expect(find.text('Tên hiển thị cần từ 2 đến 80 ký tự.'), findsNothing);
      expect(find.text('Vui lòng nhập địa chỉ email hợp lệ.'), findsNothing);
      expect(find.text('Mật khẩu cần ít nhất 12 ký tự.'), findsNothing);
      expect(find.text('Mật khẩu xác nhận chưa khớp.'), findsNothing);
      expect(
        find.text('Bạn cần chấp thuận điều khoản để tạo tài khoản.'),
        findsNothing,
      );
      expect(find.text('Email đã tồn tại.'), findsOneWidget);
    },
  );

  testWidgets('verify screen counts down with pump, resends, and opens inbox', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.path.endsWith('/auth/signup')) {
          return jsonResponse(<String, String>{'message': 'Kiểm tra email.'});
        }
        if (options.path.endsWith('/auth/resend')) {
          return jsonResponse(<String, String>{'message': 'Đã gửi lại email.'});
        }
        return jsonResponse(<String, String>{'message': 'ok'});
      },
    );
    addTearDown(harness.dispose);
    await harness.pump(tester);
    await _submitValidSignUp(tester);
    expect(find.byType(VerifyEmailView), findsOneWidget);
    expect(find.text('GỬI LẠI SAU 00:45'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('GỬI LẠI SAU 00:44'), findsOneWidget);

    await tester.pump(const Duration(seconds: 44));
    await tester.tap(find.widgetWithText(TextButton, 'Gửi lại email xác minh'));
    await tester.pumpAndSettle();
    final RequestOptions resend = harness.adapter.requests.singleWhere(
      (RequestOptions request) => request.path.endsWith('/auth/resend'),
    );
    expect(resend.data, <String, String>{'email': 'user@example.com'});
    expect(find.text('Đã gửi lại email.'), findsOneWidget);

    harness.inboxLauncher.error = StateError('no inbox');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Mở ứng dụng email'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Không thể mở ứng dụng email. Vui lòng kiểm tra email thủ công.',
      ),
      findsOneWidget,
    );
    expect(harness.inboxLauncher.calls, 1);
  });

  testWidgets(
    'forgot password success preserves server text and changes resend label',
    (WidgetTester tester) async {
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) async => jsonResponse(
          <String, String>{'message': 'Liên kết đặt lại đã được gửi.'},
        ),
      );
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await _openForgot(tester);
      await tester.enterText(find.byType(TextField), 'user@example.com');
      await tester.tap(
        find.widgetWithText(ElevatedButton, 'Gửi liên kết đặt lại'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Liên kết đặt lại đã được gửi.'), findsOneWidget);
      expect(find.text('Gửi lại liên kết'), findsOneWidget);
    },
  );

  testWidgets(
    'forgot password failure leaves the initial button label unchanged',
    (WidgetTester tester) async {
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) async => jsonResponse(
          <String, String>{'message': 'Dịch vụ email tạm thời chưa khả dụng.'},
          statusCode: 503,
        ),
      );
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await _openForgot(tester);
      await tester.enterText(find.byType(TextField), 'user@example.com');
      await tester.tap(
        find.widgetWithText(ElevatedButton, 'Gửi liên kết đặt lại'),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Dịch vụ email tạm thời chưa khả dụng.'),
        findsOneWidget,
      );
      expect(find.text('Gửi liên kết đặt lại'), findsOneWidget);
      expect(find.text('Gửi lại liên kết'), findsNothing);
    },
  );
}

Future<void> _openSignIn(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
  await tester.pumpAndSettle();
}

Future<void> _fillSignIn(WidgetTester tester) async {
  final Finder fields = find.byType(TextField);
  await tester.enterText(fields.at(0), 'user@example.com');
  await tester.enterText(fields.at(1), 'password');
}

Future<void> _submitValidSignUp(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(OutlinedButton, 'Tạo tài khoản'));
  await tester.pumpAndSettle();
  final Finder fields = find.byType(TextField);
  await tester.enterText(fields.at(0), 'Nguyễn Minh Anh');
  await tester.enterText(fields.at(1), 'user@example.com');
  await tester.enterText(fields.at(2), 'long-enough-password');
  await tester.enterText(fields.at(3), 'long-enough-password');
  await tester.ensureVisible(find.byType(Checkbox).first);
  await tester.tap(find.byType(Checkbox).first);
  await tester.ensureVisible(
    find.widgetWithText(ElevatedButton, 'Tạo tài khoản'),
  );
  await tester.tap(find.widgetWithText(ElevatedButton, 'Tạo tài khoản'));
  await tester.pumpAndSettle();
}

Future<void> _openForgot(WidgetTester tester) async {
  await _openSignIn(tester);
  await tester.tap(find.text('Quên mật khẩu?').last);
  await tester.pumpAndSettle();
  expect(find.byType(ForgotPasswordView), findsOneWidget);
}
