import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:pose_mobile/features/account/controllers/privacy_controller.dart';
import 'package:pose_mobile/features/account/services/account_service.dart';
import 'package:pose_mobile/features/account/views/privacy_view.dart';
import 'package:pose_mobile/features/account/views/widgets/toggle_switch_row.dart';
import 'package:pose_mobile/core/router/app_routes.dart';
import 'package:pose_mobile/core/widgets/link_button.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';
import 'package:pose_mobile/features/auth/models/role.dart';

import '../../support/app_harness.dart';

Future<ResponseBody> _response(RequestOptions options) async {
  if (options.path == '/account/contact-consents') {
    return jsonResponse(<String, dynamic>{
      'phone_verified': true,
      'purposes': <Map<String, dynamic>>[
        <String, dynamic>{'purpose': 'Call', 'granted': false},
      ],
    });
  }
  if (options.path == '/account/lead-behavior') {
    return jsonResponse(<String, dynamic>{'enabled': true});
  }
  return jsonResponse(<String, dynamic>{
    'enabled': false,
    'behavior_enabled': true,
    'email': 'minh@example.com',
  });
}

Widget _privacyApp(AppHarness harness) {
  return MaterialApp(home: _privacyBody(harness));
}

Widget _privacyBody(AppHarness harness) {
  return MultiProvider(
    providers: <SingleChildWidget>[
      ChangeNotifierProvider<SessionController>.value(value: harness.sessions),
      Provider<AccountService>.value(value: AccountService(harness.client)),
    ],
    child: const PrivacyView(),
  );
}

void main() {
  test('privacy controller ignores a result after dispose', () async {
    final Completer<ResponseBody> pending = Completer<ResponseBody>();
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.path == '/account/contact-consents') return pending.future;
        return _response(options);
      },
    );
    final PrivacyController controller = PrivacyController(
      AccountService(harness.client),
    );
    final Future<void> load = controller.load();
    controller.dispose();
    pending.complete(
      jsonResponse(<String, dynamic>{'phone_verified': true, 'purposes': []}),
    );
    await load;
    harness.dispose();
  });

  test('privacy retry clears the section loading state', () async {
    final AppHarness harness = AppHarness(handler: _response);
    final PrivacyController controller = PrivacyController(
      AccountService(harness.client),
    );
    await controller.load();
    await controller.retryMarketing();
    expect(controller.marketingLoading, isFalse);
    expect(controller.marketingError, isNull);
    harness.dispose();
  });

  test('privacy retry can refresh a failed section alone', () async {
    int marketingCalls = 0;
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.path == '/account/marketing-email') {
          marketingCalls++;
          if (marketingCalls == 1) {
            return jsonResponse(<String, String>{
              'message': 'Không tải được email.',
            }, statusCode: 500);
          }
        }
        return _response(options);
      },
    );
    final PrivacyController controller = PrivacyController(
      AccountService(harness.client),
    );
    await controller.load();
    expect(controller.marketingError, 'Không tải được email.');
    await controller.retryMarketing();
    expect(controller.marketingError, isNull);
    expect(controller.marketing?.email, 'minh@example.com');
    harness.dispose();
  });

  testWidgets('sales privacy shows only the call consent row', (tester) async {
    final AppHarness harness = AppHarness(handler: _response);
    await harness.sessions.setSession(storedSession(role: UserRole.sales));
    await tester.pumpWidget(_privacyApp(harness));
    await tester.pumpAndSettle();
    expect(find.byType(ToggleSwitchRow), findsOneWidget);
    expect(find.textContaining('Nh'), findsNothing);
    expect(find.text('Cá nhân hoá gợi ý'), findsNothing);
    harness.dispose();
  });

  testWidgets('privacy page retries one failed section', (tester) async {
    int marketingCalls = 0;
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.path == '/account/marketing-email') {
          marketingCalls++;
          if (marketingCalls == 1) {
            return jsonResponse(<String, String>{
              'message': 'Email error',
            }, statusCode: 500);
          }
        }
        return _response(options);
      },
    );
    await harness.sessions.setSession(storedSession());
    await tester.pumpWidget(_privacyApp(harness));
    await tester.pumpAndSettle();
    expect(find.text('Email error'), findsOneWidget);
    await tester.tap(find.byType(LinkButton).first);
    await tester.pumpAndSettle();
    expect(find.byType(ToggleSwitchRow), findsNWidgets(3));
    expect(find.text('Email error'), findsNothing);
    harness.dispose();
  });

  testWidgets('privacy page shows a snackbar after a failed switch', (
    tester,
  ) async {
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.path == '/account/contact-consents' &&
            options.method == 'POST') {
          return jsonResponse(<String, String>{
            'message': 'Save error',
          }, statusCode: 500);
        }
        return _response(options);
      },
    );
    await harness.sessions.setSession(storedSession());
    await tester.pumpWidget(_privacyApp(harness));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ToggleSwitchRow).first);
    await tester.pumpAndSettle();
    expect(find.text('Save error'), findsOneWidget);
    harness.dispose();
  });

  testWidgets('privacy confirmation closes outside without saving', (
    tester,
  ) async {
    final AppHarness harness = AppHarness(handler: _response);
    await harness.sessions.setSession(storedSession());
    await tester.pumpWidget(_privacyApp(harness));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ToggleSwitchRow).at(2));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tapAt(const Offset(1, 1));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(
      harness.adapter.requests.where(
        (RequestOptions request) =>
            request.path == '/account/lead-behavior' && request.method == 'PUT',
      ),
      isEmpty,
    );
    harness.dispose();
  });

  testWidgets('phone verification reloads privacy when the route returns', (
    tester,
  ) async {
    int contactCalls = 0;
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.path == '/account/contact-consents') {
          contactCalls++;
          return jsonResponse(<String, dynamic>{
            'phone_verified': contactCalls > 1,
            'purposes': <Map<String, dynamic>>[
              <String, dynamic>{'purpose': 'Call', 'granted': false},
            ],
          });
        }
        return _response(options);
      },
    );
    await harness.sessions.setSession(storedSession());
    final GoRouter router = GoRouter(
      initialLocation: AppRoutePaths.privacy,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutePaths.privacy,
          builder: (_, _) => _privacyBody(harness),
        ),
        GoRoute(
          path: AppRoutePaths.phone,
          builder: (_, _) => const Scaffold(body: Text('phone page')),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(LinkButton).first);
    await tester.pumpAndSettle();
    expect(find.text('phone page'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(contactCalls, 2);
    expect(find.byType(ToggleSwitchRow), findsNWidgets(3));
    expect(find.text('Xác minh ngay'), findsNothing);
    router.dispose();
    harness.dispose();
  });

  testWidgets('turning personalization off can be cancelled or confirmed', (
    tester,
  ) async {
    final AppHarness harness = AppHarness(handler: _response);
    await harness.sessions.setSession(storedSession());
    await tester.pumpWidget(_privacyApp(harness));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cá nhân hoá gợi ý'));
    await tester.pumpAndSettle();
    expect(find.text('Tắt cá nhân hoá gợi ý?'), findsOneWidget);
    await tester.tap(find.text('Huỷ'));
    await tester.pumpAndSettle();
    expect(
      harness.adapter.requests.where(
        (RequestOptions request) =>
            request.path == '/account/lead-behavior' && request.method == 'PUT',
      ),
      isEmpty,
    );
    await tester.tap(find.text('Cá nhân hoá gợi ý'));
    await tester.pump();
    await tester.tap(find.text('Xác nhận'));
    await tester.pumpAndSettle();
    expect(
      harness.adapter.requests.where(
        (RequestOptions request) =>
            request.path == '/account/lead-behavior' && request.method == 'PUT',
      ),
      hasLength(1),
    );
    harness.dispose();
  });

  testWidgets(
    'email on while personalization is off asks before both requests',
    (tester) async {
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) async {
          if (options.path == '/account/lead-behavior' &&
              options.method == 'GET') {
            return jsonResponse(<String, dynamic>{'enabled': false});
          }
          if (options.path == '/account/lead-behavior' &&
              options.method == 'PUT') {
            return jsonResponse(<String, dynamic>{'enabled': true});
          }
          return _response(options);
        },
      );
      await harness.sessions.setSession(storedSession());
      await tester.pumpWidget(_privacyApp(harness));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nhận email gợi ý bất động sản'));
      await tester.pump();
      expect(find.text('Bật cả cá nhân hoá gợi ý?'), findsOneWidget);
      await tester.tap(find.text('Xác nhận'));
      await tester.pumpAndSettle();
      expect(
        harness.adapter.requests.where(
          (RequestOptions request) => request.method == 'PUT',
        ),
        hasLength(2),
      );
      harness.dispose();
    },
  );

  testWidgets('privacy fits at 320 px with 1.3 text scale', (tester) async {
    final AppHarness harness = AppHarness(handler: _response);
    await harness.sessions.setSession(storedSession());
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: SizedBox(
            width: 320,
            height: 640,
            child: MultiProvider(
              providers: <SingleChildWidget>[
                ChangeNotifierProvider<SessionController>.value(
                  value: harness.sessions,
                ),
                Provider<AccountService>.value(
                  value: AccountService(harness.client),
                ),
              ],
              child: const PrivacyView(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ToggleSwitchRow), findsNWidgets(3));
    expect(find.textContaining('Xem ch'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -360));
    await tester.pumpAndSettle();
    expect(find.byType(ToggleSwitchRow), findsNWidgets(3));
    expect(find.textContaining('Xem ch'), findsOneWidget);
    expect(tester.takeException(), isNull);
    harness.dispose();
  });
}
