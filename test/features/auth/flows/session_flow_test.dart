import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/account/views/account_view.dart';
import 'package:pose_mobile/features/auth/views/account_blocked_view.dart';
import 'package:pose_mobile/features/auth/views/sign_in_view.dart';
import 'package:pose_mobile/features/shell/views/user_shell.dart';

import '../../../support/app_harness.dart';

void main() {
  testWidgets(
    'valid stored session reaches the correct home without auth requests',
    (WidgetTester tester) async {
      final AppHarness harness = AppHarness();
      await harness.storage.write(storedSession());
      addTearDown(harness.dispose);
      await harness.pump(tester);

      expect(find.byType(UserShell), findsOneWidget);
      await tester.tap(find.text('Tài khoản'));
      await tester.pumpAndSettle();
      expect(find.text('Minh Anh'), findsOneWidget);
      expect(find.byType(AccountView), findsOneWidget);
      expect(
        harness.adapter.requests.where(
          (RequestOptions request) => request.path.startsWith('/auth/'),
        ),
        isEmpty,
      );
    },
  );

  testWidgets('expired stored session refreshes once and persists new tokens', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = AppHarness();
    harness.adapter.handler = (RequestOptions options) async {
      return jsonResponse(
        sessionJson(accessToken: 'new-access', refreshToken: 'new-refresh'),
      );
    };
    await harness.storage.write(storedSession(expiresAt: DateTime.utc(2020)));
    addTearDown(harness.dispose);
    await harness.pump(tester);

    expect(find.byType(UserShell), findsOneWidget);
    final List<RequestOptions> authRequests = harness.adapter.requests
        .where((RequestOptions request) => request.path.startsWith('/auth/'))
        .toList();
    expect(authRequests, hasLength(1));
    expect(authRequests.single.data, <String, String>{
      'refreshToken': 'refresh-token',
    });
    expect(harness.store.values.values.single, contains('new-access'));
    expect(harness.store.values.values.single, contains('new-refresh'));
  });

  testWidgets('expired offline session shows retry and then reaches home', (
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
    await harness.storage.write(storedSession(expiresAt: DateTime.utc(2020)));
    addTearDown(harness.dispose);
    await harness.pump(tester);

    expect(find.text('Không có kết nối mạng'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
    harness.adapter.handler = (RequestOptions _) async =>
        jsonResponse(sessionJson(accessToken: 'retried-access'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Thử lại'));
    await tester.pumpAndSettle();

    expect(find.byType(UserShell), findsOneWidget);
    expect(harness.store.values.values.single, contains('retried-access'));
  });

  testWidgets(
    'expired 401 session shows the reason once and clears it after returning',
    (WidgetTester tester) async {
      const String reason =
          'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) async => jsonResponse(
          <String, String>{'message': 'expired'},
          statusCode: 401,
        ),
      );
      await harness.storage.write(storedSession(expiresAt: DateTime.utc(2020)));
      addTearDown(harness.dispose);
      await harness.pump(tester);

      expect(find.byType(SignInView), findsOneWidget);
      expect(find.text(reason), findsOneWidget);
      await tester.tap(find.byType(OutlinedButton).first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
      await tester.pumpAndSettle();

      expect(find.byType(SignInView), findsOneWidget);
      expect(find.text(reason), findsNothing);
    },
  );

  testWidgets(
    'expired 403 session reaches blocked screen and another account is usable',
    (WidgetTester tester) async {
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) async =>
            jsonResponse(<String, String>{
              'message':
                  'Tài khoản đã bị vô hiệu hóa hoặc phiên không còn hợp lệ.',
            }, statusCode: 403),
      );
      await harness.storage.write(storedSession(expiresAt: DateTime.utc(2020)));
      addTearDown(harness.dispose);
      await harness.pump(tester);

      expect(find.byType(AccountBlockedView), findsOneWidget);
      await tester.tap(
        find.widgetWithText(OutlinedButton, 'Đăng nhập tài khoản khác'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SignInView), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(2));
    },
  );

  testWidgets(
    'sign-out sends the old bearer, clears storage, and returns Welcome when API fails',
    (WidgetTester tester) async {
      final AppHarness harness = AppHarness();
      await harness.storage.write(storedSession());
      addTearDown(harness.dispose);
      await harness.pump(tester);
      harness.adapter.handler = (RequestOptions options) async {
        if (options.path.endsWith('/signout')) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }
        return jsonResponse(<String, String>{'message': 'ok'});
      };

      await tester.tap(find.text('Tài khoản'));
      await tester.pumpAndSettle();
      final Finder signOutButton = find.widgetWithText(
        OutlinedButton,
        'Đăng xuất',
      );
      await tester.ensureVisible(signOutButton);
      await tester.tap(signOutButton);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('sign-out-confirm')));
      await tester.pumpAndSettle();

      expect(find.text('TERAVA'), findsOneWidget);
      expect(harness.store.values, isEmpty);
      final RequestOptions signOut = harness.adapter.requests.singleWhere(
        (RequestOptions request) => request.path.endsWith('/signout'),
      );
      expect(signOut.headers['Authorization'], 'Bearer access-token');
    },
  );
}
