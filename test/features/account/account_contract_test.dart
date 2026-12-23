// Acceptance cases for the account pages, written by the reviewer.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/account/views/account_view.dart';
import 'package:pose_mobile/features/account/views/profile_edit_view.dart';
import 'package:pose_mobile/features/auth/models/role.dart';
import 'package:pose_mobile/features/auth/models/session.dart';
import 'package:pose_mobile/features/auth/models/user.dart';

import '../../support/app_harness.dart';

const ValueKey<String> _confirm = ValueKey<String>('sign-out-confirm');
const String _nameError = 'Họ và tên phải có từ 2 đến 80 ký tự.';

Map<String, dynamic> _profile({
  String name = 'Trần Văn Cũ',
  String phone = '+84909123456',
  int version = 1,
}) => <String, dynamic>{
  'message': 'Đã lưu.',
  'profile': <String, dynamic>{
    'name': name,
    'phone': phone,
    'phoneVerified': true,
    'notificationsEnabled': true,
    'version': version,
  },
};

Session _session(String id, String email, String name) => Session(
  accessToken: 'token-$id',
  refreshToken: 'refresh-$id',
  expiresAt: DateTime.utc(2027),
  role: UserRole.user,
  user: AuthUser(id: id, email: email, name: name),
);

Future<AppHarness> _open(
  WidgetTester tester, {
  HarnessRequestHandler? handler,
  Session? session,
}) async {
  final AppHarness harness = AppHarness(
    handler:
        handler ??
        (RequestOptions options) async => jsonResponse(
          options.path == '/account/profile'
              ? _profile()
              : <String, String>{'message': 'ok'},
        ),
  );
  addTearDown(harness.dispose);
  await harness.storage.write(session ?? storedSession());
  await harness.pump(tester);
  await tester.tap(find.text('Tài khoản'));
  await tester.pumpAndSettle();
  return harness;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

Future<void> _openForm(WidgetTester tester) =>
    _tap(tester, find.text('Thông tin cá nhân'));

int _signOuts(AppHarness harness) => harness.adapter.requests
    .where((RequestOptions value) => value.path.endsWith('/signout'))
    .length;

void _screen(WidgetTester tester, Size size, double scale) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

void main() {
  testWidgets('sign-out leaves at once while the server still sleeps', (
    tester,
  ) async {
    final Completer<ResponseBody> answer = Completer<ResponseBody>();
    final AppHarness harness = await _open(
      tester,
      handler: (RequestOptions options) async =>
          options.path.endsWith('/signout')
          ? answer.future
          : jsonResponse(_profile()),
    );
    await _tap(tester, find.text('Đăng xuất'));
    await tester.tap(find.byKey(_confirm));
    await tester.tap(find.byKey(_confirm), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_signOuts(harness), 1);
    expect(harness.store.values, isEmpty);
    expect(find.byType(AccountView), findsNothing);
    expect(find.byKey(_confirm), findsNothing);
    answer.complete(jsonResponse(<String, String>{'message': 'ok'}));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('sign-out works without a connection', (tester) async {
    final AppHarness harness = await _open(
      tester,
      handler: (RequestOptions options) async {
        if (options.path.endsWith('/signout')) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }
        return jsonResponse(_profile());
      },
    );
    await _tap(tester, find.text('Đăng xuất'));
    await tester.tap(find.byKey(_confirm));
    await tester.pumpAndSettle();
    expect(harness.store.values, isEmpty);
    expect(find.byType(AccountView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the dialog covers the tab bar and closes outside or by back', (
    tester,
  ) async {
    final AppHarness harness = await _open(tester);
    final Offset home = tester.getCenter(find.text('Trang chủ').last);
    await _tap(tester, find.text('Đăng xuất'));
    await tester.tapAt(home);
    await tester.pumpAndSettle();
    expect(find.byKey(_confirm), findsNothing);
    expect(find.byType(AccountView), findsOneWidget);
    await _tap(tester, find.text('Đăng xuất'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(_confirm), findsNothing);
    expect(find.byType(AccountView), findsOneWidget);
    expect(_signOuts(harness), 0);
  });

  testWidgets('the next person sees nothing of the one before', (tester) async {
    final Completer<ResponseBody> second = Completer<ResponseBody>();
    bool changed = false;
    final AppHarness harness = await _open(
      tester,
      session: _session('one', 'cu@example.com', 'Trần Văn Cũ'),
      handler: (RequestOptions options) async {
        if (options.path != '/account/profile') {
          return jsonResponse(<String, String>{'message': 'ok'});
        }
        return changed ? second.future : jsonResponse(_profile());
      },
    );
    expect(find.text('Trần Văn Cũ'), findsOneWidget);
    await _tap(tester, find.text('Đăng xuất'));
    await tester.tap(find.byKey(_confirm));
    await tester.pumpAndSettle();
    changed = true;
    unawaited(
      harness.sessions.setSession(
        _session('two', 'moi@example.com', 'Lê Thị Mới'),
      ),
    );
    for (int step = 0; step < 15; step++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.text('Tài khoản'));
    for (int step = 0; step < 15; step++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(AccountView), findsOneWidget);
    expect(find.textContaining('Trần Văn Cũ'), findsNothing);
    expect(find.textContaining('cu@example.com'), findsNothing);
    expect(find.textContaining('909 123 456'), findsNothing);
    second.complete(
      jsonResponse(_profile(name: 'Lê Thị Mới', phone: '+84911222333')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lê Thị Mới'), findsOneWidget);
    expect(find.text('moi@example.com'), findsOneWidget);
  });

  testWidgets('keyboard on a small phone keeps name and save in sight', (
    tester,
  ) async {
    _screen(tester, const Size(320, 568), 1.3);
    await _open(tester);
    await _openForm(tester);
    await tester.tap(find.byType(TextField));
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final Rect field = tester.getRect(find.byType(TextField));
    final Rect save = tester.getRect(find.text('Lưu thay đổi'));
    expect(save.bottom, lessThanOrEqualTo(568 - 280));
    expect(field.top, greaterThanOrEqualTo(0));
    expect(field.bottom, lessThanOrEqualTo(save.top));
  });

  testWidgets('long name and address fit on both pages', (tester) async {
    _screen(tester, const Size(320, 640), 1.3);
    await _open(
      tester,
      session: _session('one', '${'a' * 58}@example.com', 'x'),
      handler: (RequestOptions options) async => jsonResponse(
        options.path == '/account/profile'
            ? _profile(name: 'Nguyễn ' * 11)
            : <String, String>{'message': 'ok'},
      ),
    );
    expect(tester.takeException(), isNull);
    await _openForm(tester);
    expect(find.byType(ProfileEditView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the name error waits until the field is left', (tester) async {
    await _open(tester);
    await _openForm(tester);
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'A');
    await tester.pumpAndSettle();
    expect(find.text(_nameError), findsNothing);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.text(_nameError), findsOneWidget);
  });

  testWidgets('a form that failed to load can be loaded and saved', (
    tester,
  ) async {
    bool broken = true;
    final List<Object?> sent = <Object?>[];
    await _open(
      tester,
      handler: (RequestOptions options) async {
        if (options.path != '/account/profile') {
          return jsonResponse(<String, String>{'message': 'ok'});
        }
        if (broken) {
          return jsonResponse(<String, String>{
            'message': 'Không tải được hồ sơ.',
          }, statusCode: 500);
        }
        if (options.method == 'PATCH') {
          sent.add(options.data);
          return jsonResponse(_profile(name: 'Tên Mới', version: 2));
        }
        return jsonResponse(_profile());
      },
    );
    await _openForm(tester);
    expect(find.text('Không tải được hồ sơ.'), findsWidgets);
    broken = false;
    await _tap(tester, find.text('Thử lại'));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Trần Văn Cũ',
    );
    await tester.enterText(find.byType(TextField), 'Tên Mới');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Lưu thay đổi'));
    expect(sent, hasLength(1));
    expect(find.text('Đã lưu.'), findsOneWidget);
  });

  testWidgets('pulling down asks once and shows the new data', (tester) async {
    int loads = 0;
    await _open(
      tester,
      handler: (RequestOptions options) async {
        if (options.path != '/account/profile') {
          return jsonResponse(<String, String>{'message': 'ok'});
        }
        loads++;
        return jsonResponse(_profile(name: 'Tên lần $loads'));
      },
    );
    expect(loads, 1);
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, 320),
    );
    await tester.pumpAndSettle();
    expect(loads, 2);
    expect(find.text('Tên lần 2'), findsOneWidget);
  });
}
