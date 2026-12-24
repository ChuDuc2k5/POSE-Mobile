import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/widgets/primary_button.dart';
import 'package:pose_mobile/features/account/views/delete_account_view.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';
import 'package:pose_mobile/features/auth/models/role.dart';
import 'package:pose_mobile/features/auth/services/session_storage.dart';
import 'package:pose_mobile/features/recent/controllers/recently_viewed_controller.dart';

import '../../support/app_harness.dart';

void main() {
  late AppHarness harness;
  late bool requiresPassword;
  late FutureOr<ResponseBody> Function(RequestOptions request) onDelete;
  late FutureOr<ResponseBody> Function() onInfo;
  bool gone = false;

  setUp(() {
    gone = false;
    requiresPassword = true;
    onInfo = () =>
        jsonResponse(<String, dynamic>{'requiresPassword': requiresPassword});
    onDelete = (_) {
      gone = true;
      return jsonResponse(<String, String>{'message': 'Đã xoá tài khoản.'});
    };
  });

  ResponseBody refuse(int status, String message, [String? code]) =>
      jsonResponse(<String, String>{
        'message': message,
        'code': ?code,
      }, statusCode: status);

  Future<void> open(
    WidgetTester tester, {
    UserRole role = UserRole.user,
  }) async {
    harness = AppHarness(
      handler: (RequestOptions request) async {
        // Once deleted, the server refuses this account everywhere.
        if (gone) return refuse(401, 'Phiên không hợp lệ.');
        if (request.path == '/account/deletion') {
          return request.method == 'GET' ? await onInfo() : onDelete(request);
        }
        return jsonResponse(<String, dynamic>{'items': <dynamic>[]});
      },
    );
    await harness.storage.write(storedSession(role: role));
    harness.store.values[RecentlyViewedController.key('user-1')] = '[]';
    harness.store.values['assistant_history_pins:user-1'] = '[]';
    addTearDown(harness.dispose);
    await harness.pump(tester);
    if (role == UserRole.user) {
      await tester.tap(find.text('Tài khoản'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Xoá tài khoản'));
      await tester.tap(find.text('Xoá tài khoản'));
      await tester.pumpAndSettle();
      expect(find.byType(DeleteAccountView), findsOneWidget);
    }
  }

  final Finder button = find.byType(PrimaryButton);
  Iterable<RequestOptions> deletions() => harness.adapter.requests.where(
    (RequestOptions r) => r.path == '/account/deletion' && r.method == 'POST',
  );

  Future<void> understand(WidgetTester tester) async {
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester) async {
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('deletes with the password, then signs out and forgets', (
    WidgetTester tester,
  ) async {
    await open(tester);
    expect(tester.widget<PrimaryButton>(button).onPressed, isNull);
    await understand(tester);
    await tester.enterText(find.byType(TextField), 'Secret-1');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Tài khoản của bạn đã được xoá.'), findsOneWidget);
    await tester.pumpAndSettle();

    expect(deletions().single.data, <String, dynamic>{
      'confirm': true,
      'password': 'Secret-1',
    });
    expect(harness.sessions.status, SessionStatus.signedOut);
    expect(harness.sessions.reason, isNull);
    expect(find.byType(DeleteAccountView), findsNothing);
    expect(find.textContaining('hết hạn'), findsNothing);
    expect(harness.store.values, isNot(contains(SessionStorage.key)));
    expect(
      harness.store.values.keys.where((String key) => key.contains('user-1')),
      isEmpty,
    );
  });

  testWidgets('a Google or Facebook account is not asked for a password', (
    WidgetTester tester,
  ) async {
    requiresPassword = false;
    await open(tester);
    expect(find.byType(TextField), findsNothing);
    await understand(tester);
    await press(tester);
    expect(deletions().single.data, <String, dynamic>{'confirm': true});
    expect(harness.sessions.status, SessionStatus.signedOut);
  });

  testWidgets('an empty or wrong password deletes nothing', (
    WidgetTester tester,
  ) async {
    onDelete = (_) => refuse(400, 'Mật khẩu không đúng.', 'PASSWORD_WRONG');
    await open(tester);
    await understand(tester);
    await press(tester);
    expect(find.text('Vui lòng nhập mật khẩu.'), findsOneWidget);
    expect(deletions(), isEmpty);
    await tester.enterText(find.byType(TextField), 'nope');
    await press(tester);
    expect(find.text('Mật khẩu không đúng.'), findsOneWidget);
    expect(harness.sessions.isSignedIn, isTrue);
    await tester.enterText(find.byType(TextField), 'other');
    await tester.pumpAndSettle();
    expect(find.text('Mật khẩu không đúng.'), findsNothing);
  });

  testWidgets('a server failure keeps the account signed in to try again', (
    WidgetTester tester,
  ) async {
    onDelete = (_) => refuse(503, 'Chưa thể xoá tài khoản.');
    await open(tester);
    await understand(tester);
    await tester.enterText(find.byType(TextField), 'Secret-1');
    await press(tester);
    expect(find.byType(DeleteAccountView), findsOneWidget);
    expect(harness.sessions.isSignedIn, isTrue);
    expect(tester.widget<PrimaryButton>(button).loading, isFalse);
    expect(tester.widget<PrimaryButton>(button).onPressed, isNotNull);
    expect(harness.store.values, contains(SessionStorage.key));
  });

  testWidgets('cannot leave or send twice while deleting', (
    WidgetTester tester,
  ) async {
    final Completer<ResponseBody> reply = Completer<ResponseBody>();
    onDelete = (_) => reply.future;
    await open(tester);
    await understand(tester);
    await tester.enterText(find.byType(TextField), 'Secret-1');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pump();
    await tester.tap(button, warnIfMissed: false);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(DeleteAccountView), findsOneWidget);
    expect(deletions(), hasLength(1));
    gone = true;
    reply.complete(jsonResponse(<String, String>{'message': 'ok'}));
    await tester.pumpAndSettle();
    expect(harness.sessions.status, SessionStatus.signedOut);
  });

  testWidgets('information that fails to load can be tried again', (
    WidgetTester tester,
  ) async {
    onInfo = () => refuse(400, 'Chưa thể tải thông tin tài khoản.');
    await open(tester);
    expect(find.text('Chưa thể tải thông tin tài khoản.'), findsOneWidget);
    expect(button, findsNothing);
    onInfo = () => jsonResponse(<String, dynamic>{'requiresPassword': true});
    await tester.ensureVisible(find.text('Thử lại'));
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('staff accounts cannot open it', (WidgetTester tester) async {
    await open(tester, role: UserRole.sales);
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .go('/account/delete');
    await tester.pumpAndSettle();
    expect(find.byType(DeleteAccountView), findsNothing);
  });
}
