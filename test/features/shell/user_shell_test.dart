import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/app/app.dart';
import 'package:pose_mobile/app/dependencies.dart';
import 'package:pose_mobile/core/router/app_routes.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/property/models/property.dart';
import 'package:pose_mobile/features/shell/views/user_shell.dart';

import '../../support/app_harness.dart';

void main() {
  testWidgets('shell hides and restores the bar for chat and keyboard state', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = AppHarness(initialSession: storedSession());
    addTearDown(harness.dispose);
    await harness.sessions.restore();
    final _TestChatController chat = _TestChatController(
      harness.dependencies.assistant,
    );
    final AppDependencies dependencies = AppDependencies(
      config: harness.dependencies.config,
      api: harness.dependencies.api,
      auth: harness.dependencies.auth,
      sessions: harness.dependencies.sessions,
      google: harness.dependencies.google,
      facebook: harness.dependencies.facebook,
      emailInbox: harness.dependencies.emailInbox,
      store: harness.dependencies.store,
      appointments: harness.dependencies.appointments,
      properties: harness.dependencies.properties,
      favorites: harness.dependencies.favorites,
      assistant: harness.dependencies.assistant,
      chat: chat,
      history: harness.dependencies.history,
      account: harness.dependencies.account,
      profile: harness.dependencies.profile,
    );
    await tester.pumpWidget(TeravaApp(dependencies: dependencies));
    await _settleChat(tester);

    expect(find.byKey(const ValueKey<String>('visible-nav')), findsOneWidget);
    final GoRouter router = GoRouter.of(tester.element(find.byType(UserShell)));
    await tester.tap(find.byKey(const ValueKey<String>('bottom-nav-item-2')));
    await _settleChat(tester);

    chat.hasMessages = true;
    chat.notifyListeners();
    await _settleChat(tester);
    expect(find.byKey(const ValueKey<String>('hidden-nav')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('visible-nav')), findsNothing);
    await tester.tapAt(const Offset(200, 580));
    await tester.pump();
    expect(
      router.routeInformationProvider.value.uri.path,
      AppRoutePaths.assistant,
    );

    chat.startNew();
    await _settleChat(tester);
    expect(find.byKey(const ValueKey<String>('visible-nav')), findsOneWidget);
    router.go(AppRoutePaths.notifications);
    await _settleChat(tester);
    expect(find.byKey(const ValueKey<String>('visible-nav')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('bottom-nav-item-2')));
    await _settleChat(tester);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    addTearDown(tester.view.resetViewInsets);
    await _settleChat(tester);
    expect(find.byKey(const ValueKey<String>('hidden-nav')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('visible-nav')), findsNothing);

    tester.view.viewInsets = FakeViewPadding.zero;
    await _settleChat(tester);
    expect(find.byKey(const ValueKey<String>('visible-nav')), findsOneWidget);
  });

  testWidgets('opening notifications schedules one post-frame count refresh', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = AppHarness(initialSession: storedSession());
    addTearDown(harness.dispose);
    await harness.pump(tester);
    final GoRouter router = GoRouter.of(tester.element(find.byType(UserShell)));
    int notificationRequests() => harness.adapter.requests
        .where((request) => request.path == '/notifications')
        .length;
    final int initial = notificationRequests();
    router.go(AppRoutePaths.userHome);
    await tester.pumpAndSettle();
    router.go(AppRoutePaths.notifications);
    await tester.pumpAndSettle();
    expect(notificationRequests(), initial + 1);
  });
}

class _TestChatController extends ChatController {
  _TestChatController(super.service);

  bool hasMessages = false;

  @override
  List<ChatMessage> get messages => hasMessages
      ? <ChatMessage>[
          ChatMessage(
            id: 'message-1',
            role: ChatRole.user,
            text: 'Hello',
            status: ChatStatus.done,
            createdAt: DateTime.utc(2026),
          ),
        ]
      : const <ChatMessage>[];

  @override
  void startNew({Property? about}) {
    hasMessages = false;
    notifyListeners();
  }
}

Future<void> _settleChat(WidgetTester tester) async {
  for (int step = 0; step < 12; step++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
