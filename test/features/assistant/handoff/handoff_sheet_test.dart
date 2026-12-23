import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/widgets/primary_button.dart';
import 'package:pose_mobile/features/account/controllers/profile_controller.dart';
import 'package:pose_mobile/features/account/models/profile.dart';
import 'package:pose_mobile/features/account/services/account_service.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';
import 'package:pose_mobile/features/assistant/views/handoff_sheet.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';
import 'package:pose_mobile/features/auth/services/auth_api_service.dart';
import 'package:pose_mobile/features/auth/services/session_storage.dart';
import 'package:provider/provider.dart';

import '../../../support/test_doubles.dart';

Profile _profile({String phone = '0912345678', bool verified = true}) =>
    Profile(
      name: 'Test User',
      phone: phone,
      phoneVerified: verified,
      notificationsEnabled: true,
      version: 1,
    );

class _HandoffHarness {
  _HandoffHarness({
    required this.profile,
    required this.chat,
    required this.adapter,
  });

  final ProfileController profile;
  final ChatController chat;
  final FakeHttpAdapter adapter;
}

_HandoffHarness _harness({
  Profile? profile,
  int handoffStatus = 200,
  String handoffMessage = 'Request accepted',
  Completer<ResponseBody>? pendingHandoff,
}) {
  final FakeHttpAdapter adapter = FakeHttpAdapter((
    RequestOptions options,
  ) async {
    if (options.path.endsWith('/ai/handoff')) {
      if (pendingHandoff != null) return pendingHandoff.future;
      return jsonResponse(<String, dynamic>{
        'message': handoffMessage,
      }, statusCode: handoffStatus);
    }
    return jsonResponse(<String, dynamic>{});
  });
  final Dio dio = Dio()..httpClientAdapter = adapter;
  final ApiClient client = ApiClient(dio, const AppConfig());
  final SessionController session = SessionController(
    SessionStorage(MemorySecureStore()),
    api: AuthApiService(client),
    googleSignOut: () async {},
  );
  final ProfileController profileController = ProfileController(
    AccountService(client),
    session,
  )..replace(profile ?? _profile());
  final ChatController chat = ChatController(
    AssistantService(client),
    instantResponses: true,
    initialSessionId: 's1',
  );
  return _HandoffHarness(
    profile: profileController,
    chat: chat,
    adapter: adapter,
  );
}

Future<void> _pumpHandoff(WidgetTester tester, _HandoffHarness h) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  final GoRouter router = GoRouter(
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (BuildContext context, GoRouterState state) => Scaffold(
          body: Builder(
            builder: (BuildContext context) => TextButton(
              onPressed: () => showHandoffSheet(context),
              child: const Text('open handoff'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/account/phone',
        builder: (BuildContext context, GoRouterState state) =>
            const Scaffold(body: Text('phone route')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: <ChangeNotifierProvider<ChangeNotifier>>[
        ChangeNotifierProvider<ProfileController>.value(value: h.profile),
        ChangeNotifierProvider<ChatController>.value(value: h.chat),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.tap(find.text('open handoff'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void _dispose(_HandoffHarness h) {
  h.profile.dispose();
  h.chat.dispose();
}

int _handoffRequests(_HandoffHarness h) => h.adapter.requests
    .where((RequestOptions request) => request.path.endsWith('/ai/handoff'))
    .length;

/// Lets requests answer and transitions finish; the page has endless pulses.
Future<void> _settle(WidgetTester tester) async {
  for (int step = 0; step < 10; step++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('back is blocked while a handoff request is sending', (
    WidgetTester tester,
  ) async {
    final Completer<ResponseBody> pending = Completer<ResponseBody>();
    final _HandoffHarness h = _harness(pendingHandoff: pending);
    addTearDown(() => _dispose(h));
    await _pumpHandoff(tester, h);
    await tester.tap(find.byType(PrimaryButton));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.byType(PrimaryButton), findsOneWidget);
    pending.complete(jsonResponse(<String, dynamic>{'message': 'done'}));
    await _settle(tester);
    expect(find.text('done'), findsOneWidget);
  });

  testWidgets('handoff shows a loading-safe sheet', (
    WidgetTester tester,
  ) async {
    final _HandoffHarness h = _harness();
    addTearDown(() => _dispose(h));
    await _pumpHandoff(tester, h);
    expect(find.text('Gặp chuyên viên tư vấn'), findsOneWidget);
  });

  testWidgets('missing phone offers the phone route', (
    WidgetTester tester,
  ) async {
    final _HandoffHarness h = _harness(profile: _profile(phone: ''));
    addTearDown(() => _dispose(h));
    await _pumpHandoff(tester, h);
    expect(find.text('Thêm số điện thoại'), findsOneWidget);
  });

  testWidgets('unverified phone asks for verification', (
    WidgetTester tester,
  ) async {
    final _HandoffHarness h = _harness(profile: _profile(verified: false));
    addTearDown(() => _dispose(h));
    await _pumpHandoff(tester, h);
    expect(find.text('Xác minh ngay'), findsOneWidget);
  });

  testWidgets('verified phone shows a masked contact', (
    WidgetTester tester,
  ) async {
    final _HandoffHarness h = _harness();
    addTearDown(() => _dispose(h));
    await _pumpHandoff(tester, h);
    expect(find.textContaining('0912'), findsOneWidget);
    expect(find.text('Gửi yêu cầu'), findsOneWidget);
  });

  testWidgets('send displays the success state', (WidgetTester tester) async {
    final _HandoffHarness h = _harness();
    addTearDown(() => _dispose(h));
    await _pumpHandoff(tester, h);
    await tester.tap(find.text('Gửi yêu cầu'));
    await _settle(tester);
    expect(find.text('Đã chuyển yêu cầu cho chuyên viên'), findsOneWidget);
    expect(_handoffRequests(h), 1);
  });

  testWidgets('server failure keeps the request view and message', (
    WidgetTester tester,
  ) async {
    final _HandoffHarness h = _harness(
      handoffStatus: 500,
      handoffMessage: 'server failed',
    );
    addTearDown(() => _dispose(h));
    await _pumpHandoff(tester, h);
    await tester.tap(find.text('Gửi yêu cầu'));
    await _settle(tester);
    expect(find.text('server failed'), findsOneWidget);
    expect(find.text('Gửi yêu cầu'), findsOneWidget);
  });

  testWidgets('double tap sends only one handoff request', (
    WidgetTester tester,
  ) async {
    final _HandoffHarness h = _harness();
    addTearDown(() => _dispose(h));
    await _pumpHandoff(tester, h);
    await tester.tap(find.text('Gửi yêu cầu'));
    await tester.tap(find.text('Gửi yêu cầu'));
    await _settle(tester);
    expect(_handoffRequests(h), 1);
  });

  testWidgets('defer closes the sheet', (WidgetTester tester) async {
    final _HandoffHarness h = _harness();
    addTearDown(() => _dispose(h));
    await _pumpHandoff(tester, h);
    await tester.tap(find.text('Để sau'));
    await _settle(tester);
    expect(find.text('Gửi yêu cầu'), findsNothing);
    expect(find.text('open handoff'), findsOneWidget);
  });

  testWidgets('back closes a non-sending sheet', (WidgetTester tester) async {
    final _HandoffHarness h = _harness();
    addTearDown(() => _dispose(h));
    await _pumpHandoff(tester, h);
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.text('Gửi yêu cầu'), findsNothing);
  });

  testWidgets('missing phone button routes to account phone', (
    WidgetTester tester,
  ) async {
    final _HandoffHarness h = _harness(profile: _profile(phone: ''));
    addTearDown(() => _dispose(h));
    await _pumpHandoff(tester, h);
    await tester.tap(find.text('Thêm số điện thoại'));
    await _settle(tester);
    expect(find.text('phone route'), findsOneWidget);
  });

  testWidgets('unverified phone button routes to account phone', (
    WidgetTester tester,
  ) async {
    final _HandoffHarness h = _harness(profile: _profile(verified: false));
    addTearDown(() => _dispose(h));
    await _pumpHandoff(tester, h);
    await tester.tap(find.text('Xác minh ngay'));
    await _settle(tester);
    expect(find.text('phone route'), findsOneWidget);
  });

  testWidgets('phone view can defer without a request', (
    WidgetTester tester,
  ) async {
    final _HandoffHarness h = _harness(profile: _profile(verified: false));
    addTearDown(() => _dispose(h));
    await _pumpHandoff(tester, h);
    await tester.tap(find.text('Để sau'));
    await _settle(tester);
    expect(_handoffRequests(h), 0);
    expect(find.text('Xác minh ngay'), findsNothing);
  });
}
