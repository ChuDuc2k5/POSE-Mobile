import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/app/app.dart';
import 'package:pose_mobile/features/account/views/account_view.dart';
import 'package:pose_mobile/features/account/views/about_view.dart';
import 'package:pose_mobile/features/account/views/change_password_view.dart';
import 'package:pose_mobile/features/account/views/notification_settings_view.dart';
import 'package:pose_mobile/features/account/views/phone_verify_view.dart';
import 'package:pose_mobile/features/account/views/privacy_view.dart';
import 'package:pose_mobile/features/account/views/support_view.dart';
import 'package:pose_mobile/features/account/views/terms_view.dart';
import 'package:pose_mobile/features/account/views/widgets/profile_card.dart';
import 'package:pose_mobile/features/assistant/views/assistant_view.dart';
import 'package:pose_mobile/features/auth/models/role.dart';
import 'package:pose_mobile/features/appointment/views/my_appointments_view.dart';

import '../../support/app_harness.dart';

Map<String, dynamic> _profile({
  String name = 'Minh Anh',
  String phone = '+84909123456',
  bool verified = true,
  int version = 1,
}) {
  return <String, dynamic>{
    'profile': <String, dynamic>{
      'name': name,
      'phone': phone,
      'phoneVerified': verified,
      'notificationsEnabled': true,
      'version': version,
    },
    'message': 'Đã tải.',
  };
}

Future<AppHarness> _openAccount(
  WidgetTester tester, {
  UserRole role = UserRole.user,
  Map<String, dynamic>? profile,
  HarnessRequestHandler? handler,
}) async {
  final AppHarness harness = AppHarness(
    handler:
        handler ??
        (RequestOptions options) async {
          if (options.path == '/account/profile') {
            return jsonResponse(profile ?? _profile());
          }
          return jsonResponse(<String, String>{'message': 'ok'});
        },
  );
  await harness.storage.write(storedSession(role: role));
  addTearDown(harness.dispose);
  await harness.pump(tester);
  await tester.tap(find.text('Tài khoản'));
  await tester.pumpAndSettle();
  return harness;
}

Future<void> _tapRow(WidgetTester tester, String label) async {
  final Finder finder = find.text(label).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('user account card shows formatted verified phone', (
    WidgetTester tester,
  ) async {
    await _openAccount(tester);
    expect(find.text('+84 909 123 456'), findsNWidgets(2));
    expect(find.text('Đã xác minh'), findsOneWidget);
  });

  testWidgets('unverified phone uses the accent status pill', (
    WidgetTester tester,
  ) async {
    await _openAccount(tester, profile: _profile(verified: false));
    expect(find.text('Chưa xác minh'), findsOneWidget);
    expect(find.text('+84 909 123 456'), findsNWidgets(2));
  });

  testWidgets('missing phone link opens phone verification', (
    WidgetTester tester,
  ) async {
    await _openAccount(tester, profile: _profile(phone: ''));
    await _tapRow(tester, 'Thêm số điện thoại');
    expect(find.byType(PhoneVerifyView), findsOneWidget);
  });

  testWidgets('user opens personal information', (WidgetTester tester) async {
    await _openAccount(tester);
    await _tapRow(tester, 'Thông tin cá nhân');
    expect(find.text('Họ và tên'), findsOneWidget);
  });

  testWidgets('user opens password destination', (WidgetTester tester) async {
    await _openAccount(tester);
    await _tapRow(tester, 'Đổi mật khẩu');
    expect(find.byType(ChangePasswordView), findsOneWidget);
  });

  testWidgets('user appointment row opens the list', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = await _openAccount(tester);
    expect(
      tester.getTopLeft(find.text('Lịch hẹn của tôi')).dy,
      lessThan(tester.getTopLeft(find.text('Lịch sử trò chuyện AI')).dy),
    );
    await _tapRow(tester, 'Lịch hẹn của tôi');
    expect(find.byType(MyAppointmentsView), findsOneWidget);
    expect(
      harness.adapter.requests.any(
        (request) =>
            request.path == '/customer/appointments' &&
            request.queryParameters['scope'] == 'upcoming',
      ),
      isTrue,
    );
  });

  testWidgets('user opens phone destination', (WidgetTester tester) async {
    await _openAccount(tester);
    await _tapRow(tester, 'Số điện thoại');
    expect(find.byType(PhoneVerifyView), findsOneWidget);
  });

  testWidgets('user history switches the shell to the assistant tab', (
    WidgetTester tester,
  ) async {
    await _openAccount(tester);
    final Finder row = find.text('Lịch sử trò chuyện AI');
    await tester.ensureVisible(row);
    await tester.tap(row);
    // The chat page pulses for ever, so it never settles by itself.
    for (int step = 0; step < 12; step++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(AssistantView), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('bottom-nav-item-2')),
      findsOneWidget,
    );
  });

  testWidgets('user opens privacy destination', (WidgetTester tester) async {
    await _openAccount(tester);
    await _tapRow(tester, 'Quyền liên hệ');
    expect(find.byType(PrivacyView), findsOneWidget);
  });

  testWidgets('user opens notification destination', (
    WidgetTester tester,
  ) async {
    await _openAccount(tester);
    await _tapRow(tester, 'Cài đặt thông báo');
    expect(find.byType(NotificationSettingsView), findsOneWidget);
  });

  testWidgets('user opens all support destinations', (
    WidgetTester tester,
  ) async {
    await _openAccount(tester);
    await _tapRow(tester, 'Hỗ trợ');
    expect(find.byType(SupportView), findsOneWidget);
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    await _tapRow(tester, 'Điều khoản & chính sách');
    expect(find.byType(TermsView), findsOneWidget);
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    await _tapRow(tester, 'Về TERAVA');
    expect(find.byType(AboutView), findsOneWidget);
  });

  testWidgets('sales account omits user-only history', (
    WidgetTester tester,
  ) async {
    await _openAccount(tester, role: UserRole.sales);
    expect(find.text('Lịch sử trò chuyện AI'), findsNothing);
    expect(find.text('Lịch hẹn của tôi'), findsNothing);
    expect(find.text('Nhân viên Sales'), findsOneWidget);
    await _tapRow(tester, 'Đổi mật khẩu');
    expect(find.byType(ChangePasswordView), findsOneWidget);
  });

  testWidgets('profile error keeps the menu and retry loads data', (
    WidgetTester tester,
  ) async {
    int calls = 0;
    await _openAccount(
      tester,
      handler: (RequestOptions options) async {
        if (options.path == '/account/profile') {
          calls++;
          if (calls == 1) {
            return jsonResponse(<String, String>{
              'message': 'Lỗi.',
            }, statusCode: 500);
          }
          return jsonResponse(_profile(name: 'Đã tải lại'));
        }
        return jsonResponse(<String, String>{'message': 'ok'});
      },
    );
    expect(find.text('Lỗi.'), findsOneWidget);
    await _tapRow(tester, 'Thử lại');
    expect(find.text('Đã tải lại'), findsOneWidget);
    expect(find.text('Thông tin cá nhân'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('profile skeleton is shown while the first request is pending', (
    WidgetTester tester,
  ) async {
    final Completer<ResponseBody> pending = Completer<ResponseBody>();
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.path == '/account/profile') return pending.future;
        return jsonResponse(<String, String>{'message': 'ok'});
      },
    );
    await harness.storage.write(storedSession());
    addTearDown(harness.dispose);
    unawaited(harness.sessions.restore());
    await tester.pumpWidget(
      TeravaApp(key: UniqueKey(), dependencies: harness.dependencies),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tài khoản'));
    await tester.pump();
    expect(find.byType(AccountView), findsOneWidget);
    expect(find.byType(ProfileSkeleton), findsOneWidget);
    pending.complete(jsonResponse(_profile()));
    await tester.pumpAndSettle();
  });

  testWidgets('refresh failure keeps data and shows a snackbar', (
    WidgetTester tester,
  ) async {
    int calls = 0;
    await _openAccount(
      tester,
      handler: (RequestOptions options) async {
        if (options.path == '/account/profile') {
          calls++;
          return calls == 1
              ? jsonResponse(_profile())
              : jsonResponse(<String, String>{
                  'message': 'Không thể làm mới.',
                }, statusCode: 500);
        }
        return jsonResponse(<String, String>{'message': 'ok'});
      },
    );
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 420));
    await tester.pumpAndSettle();
    expect(find.text('Minh Anh'), findsOneWidget);
    expect(find.text('Không thể làm mới.'), findsOneWidget);
  });

  testWidgets('sign-out cancel sends no request', (WidgetTester tester) async {
    final AppHarness harness = await _openAccount(tester);
    await _tapRow(tester, 'Đăng xuất');
    await tester.tap(find.text('Huỷ'));
    await tester.pumpAndSettle();
    expect(
      harness.adapter.requests.where(
        (RequestOptions request) => request.path.endsWith('/signout'),
      ),
      isEmpty,
    );
  });

  testWidgets('sign-out confirm sends one request and clears the session', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = await _openAccount(tester);
    await _tapRow(tester, 'Đăng xuất');
    await tester.tap(find.byKey(const ValueKey<String>('sign-out-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('TERAVA'), findsOneWidget);
    expect(
      harness.adapter.requests
          .where((RequestOptions request) => request.path.endsWith('/signout'))
          .length,
      1,
    );
    expect(harness.store.values, isEmpty);
  });

  testWidgets('double tapping sign-out sends only one request', (
    WidgetTester tester,
  ) async {
    final Completer<ResponseBody> pending = Completer<ResponseBody>();
    final AppHarness harness = await _openAccount(
      tester,
      handler: (RequestOptions options) async {
        if (options.path.endsWith('/signout')) return pending.future;
        if (options.path == '/account/profile') return jsonResponse(_profile());
        return jsonResponse(<String, String>{'message': 'ok'});
      },
    );
    await _tapRow(tester, 'Đăng xuất');
    await tester.tap(find.byKey(const ValueKey<String>('sign-out-confirm')));
    await tester.pump(const Duration(milliseconds: 1));
    await tester.tap(find.byKey(const ValueKey<String>('sign-out-confirm')));
    expect(
      harness.adapter.requests.where(
        (RequestOptions request) => request.path.endsWith('/signout'),
      ),
      hasLength(1),
    );
    pending.complete(jsonResponse(<String, String>{'message': 'ok'}));
    await tester.pumpAndSettle();
  });

  testWidgets('menu row hover changes its painted affordance', (
    WidgetTester tester,
  ) async {
    await _openAccount(tester);
    final Finder target = find.text('Thông tin cá nhân');
    await tester.ensureVisible(target);
    final Finder tile = find
        .ancestor(of: target, matching: find.byType(AnimatedContainer))
        .first;
    final AnimatedContainer before = tester.widget<AnimatedContainer>(tile);
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(target));
    await tester.pump(const Duration(milliseconds: 220));
    final AnimatedContainer after = tester.widget<AnimatedContainer>(tile);
    expect(after.decoration != before.decoration, isTrue);
  });
}
