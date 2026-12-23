import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/account/controllers/profile_controller.dart';
import 'package:pose_mobile/features/account/models/profile.dart';
import 'package:pose_mobile/features/account/views/account_view.dart';
import 'package:pose_mobile/features/account/views/profile_edit_view.dart';
import 'package:provider/provider.dart';

import '../../support/app_harness.dart';

Map<String, dynamic> _profile({
  String name = 'Minh Anh',
  String phone = '+84909123456',
  int version = 1,
  String message = 'Đã lưu.',
}) => <String, dynamic>{
  'profile': <String, dynamic>{
    'name': name,
    'phone': phone,
    'phoneVerified': true,
    'notificationsEnabled': true,
    'version': version,
  },
  'message': message,
};

Future<AppHarness> _openProfile(
  WidgetTester tester, {
  HarnessRequestHandler? handler,
}) async {
  final AppHarness harness = AppHarness(
    handler:
        handler ??
        (RequestOptions options) async {
          if (options.path == '/account/profile') {
            if (options.method == 'PATCH') {
              final Map<String, dynamic> data = Map<String, dynamic>.from(
                options.data as Map,
              );
              return jsonResponse(
                _profile(name: data['name'] as String, version: 2),
              );
            }
            return jsonResponse(_profile());
          }
          return jsonResponse(<String, String>{'message': 'ok'});
        },
  );
  await harness.storage.write(storedSession());
  addTearDown(harness.dispose);
  await harness.pump(tester);
  await tester.tap(find.text('Tài khoản'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Thông tin cá nhân'));
  await tester.tap(find.text('Thông tin cá nhân'));
  await tester.pumpAndSettle();
  return harness;
}

Finder _nameField() => find.byType(TextField);
Finder _saveButton() => find.widgetWithText(ElevatedButton, 'Lưu thay đổi');

Future<void> _typeName(WidgetTester tester, String value) async {
  await tester.enterText(_nameField(), value);
  await tester.pump();
}

void main() {
  testWidgets('email is locked and has the immutable explanation', (
    WidgetTester tester,
  ) async {
    await _openProfile(tester);
    expect(find.text('user@example.com'), findsOneWidget);
    expect(find.text('Email đăng nhập không thể thay đổi'), findsOneWidget);
    expect(find.byIcon(LucideIcons.lockKeyhole), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('save starts disabled and enables after a valid name change', (
    WidgetTester tester,
  ) async {
    await _openProfile(tester);
    expect(tester.widget<ElevatedButton>(_saveButton()).onPressed, isNull);
    await _typeName(tester, 'Tên mới');
    expect(tester.widget<ElevatedButton>(_saveButton()).onPressed, isNotNull);
  });

  testWidgets('one-letter name shows its error after leaving the field', (
    WidgetTester tester,
  ) async {
    await _openProfile(tester);
    await _typeName(tester, 'A');
    await tester.tap(find.text('Số điện thoại'));
    await tester.pump();
    expect(find.text('Họ và tên phải có từ 2 đến 80 ký tự.'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(_saveButton()).onPressed, isNull);
  });

  testWidgets('save sends the exact profile patch body', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = await _openProfile(tester);
    await _typeName(tester, ' Tên mới ');
    await tester.tap(_saveButton());
    await tester.pumpAndSettle();
    final RequestOptions request = harness.adapter.requests.singleWhere(
      (RequestOptions value) => value.method == 'PATCH',
    );
    expect(request.data, <String, dynamic>{
      'name': 'Tên mới',
      'phone': '+84909123456',
      'notificationsEnabled': true,
      'version': 1,
    });
  });

  testWidgets('saved name is visible on the account card after returning', (
    WidgetTester tester,
  ) async {
    await _openProfile(tester);
    await _typeName(tester, 'Nguyễn Minh Tư');
    await tester.tap(_saveButton());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountView), findsOneWidget);
    expect(find.text('Nguyễn Minh Tư'), findsOneWidget);
  });

  testWidgets('409 keeps typed text and the second save uses the new version', (
    WidgetTester tester,
  ) async {
    int profiles = 0;
    int patches = 0;
    final AppHarness harness = await _openProfile(
      tester,
      handler: (RequestOptions options) async {
        if (options.path == '/account/profile' && options.method == 'GET') {
          profiles++;
          return jsonResponse(
            profiles == 1 ? _profile() : _profile(name: 'Máy chủ', version: 4),
          );
        }
        if (options.method == 'PATCH') {
          patches++;
          if (patches == 1) {
            return jsonResponse(<String, String>{
              'message': 'Hồ sơ đã đổi.',
            }, statusCode: 409);
          }
          return jsonResponse(_profile(name: 'Tên đã gõ', version: 5));
        }
        return jsonResponse(<String, String>{'message': 'ok'});
      },
    );
    await _typeName(tester, 'Tên đã gõ');
    await tester.tap(_saveButton());
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(_nameField()).controller!.text,
      'Tên đã gõ',
    );
    await tester.tap(_saveButton());
    await tester.pumpAndSettle();
    final List<RequestOptions> requests = harness.adapter.requests
        .where((RequestOptions value) => value.method == 'PATCH')
        .toList();
    expect(requests, hasLength(2));
    expect((requests.last.data as Map<String, dynamic>)['version'], 4);
  });

  testWidgets('back without changes leaves without a question', (
    WidgetTester tester,
  ) async {
    await _openProfile(tester);
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountView), findsOneWidget);
    expect(find.text('Bỏ thay đổi?'), findsNothing);
  });

  testWidgets('bar back asks and both discard choices work', (
    WidgetTester tester,
  ) async {
    await _openProfile(tester);
    await _typeName(tester, 'Tên mới');
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.text('Bỏ thay đổi?'), findsOneWidget);
    await tester.tap(find.text('Tiếp tục sửa'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileEditView), findsOneWidget);
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bỏ thay đổi'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountView), findsOneWidget);
  });

  testWidgets('system back asks before leaving changed form', (
    WidgetTester tester,
  ) async {
    await _openProfile(tester);
    await _typeName(tester, 'Tên mới');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Bỏ thay đổi?'), findsOneWidget);
    await tester.tap(find.text('Tiếp tục sửa'));
    expect(find.byType(ProfileEditView), findsOneWidget);
  });

  testWidgets('leaving is blocked while saving', (WidgetTester tester) async {
    final Completer<ResponseBody> pending = Completer<ResponseBody>();
    await _openProfile(
      tester,
      handler: (RequestOptions options) async {
        if (options.path == '/account/profile' && options.method == 'GET') {
          return jsonResponse(_profile());
        }
        if (options.method == 'PATCH') return pending.future;
        return jsonResponse(<String, String>{'message': 'ok'});
      },
    );
    await _typeName(tester, 'Tên đang lưu');
    await tester.tap(_saveButton());
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(ProfileEditView), findsOneWidget);
    pending.complete(jsonResponse(_profile(name: 'Tên đang lưu', version: 2)));
    await tester.pumpAndSettle();
  });

  testWidgets('phone replacement from another page updates the form', (
    WidgetTester tester,
  ) async {
    await _openProfile(tester);
    final ProfileController controller = tester
        .element(find.byType(ProfileEditView))
        .read<ProfileController>();
    controller.replace(
      const Profile(
        name: 'Minh Anh',
        phone: '+84123456789',
        phoneVerified: true,
        notificationsEnabled: true,
        version: 2,
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('+84 123 456 789'), findsOneWidget);
  });

  testWidgets('narrow keyboard keeps the name field and save action visible', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _openProfile(tester);
    await tester.ensureVisible(_nameField());
    await tester.tap(_nameField());
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pump();
    final Rect nameRect = tester.getRect(_nameField());
    final Rect saveRect = tester.getRect(_saveButton());
    expect(nameRect.top, greaterThanOrEqualTo(0));
    expect(nameRect.bottom, lessThanOrEqualTo(288));
    expect(saveRect.top, greaterThanOrEqualTo(0));
    expect(saveRect.bottom, lessThanOrEqualTo(288));
    expect(tester.takeException(), isNull);
  });
}
