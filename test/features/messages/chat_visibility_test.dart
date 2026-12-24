import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pose_mobile/core/router/app_routes.dart';
import 'package:pose_mobile/features/messages/services/messages_realtime.dart';
import 'package:pose_mobile/features/shell/views/user_shell.dart';

import '../../support/app_harness.dart';
import 'messages_view_test.dart'
    show baseResponse, conversationId, conversationRow;

void main() {
  testWidgets('the chat is live again after a page on top of it closes', (
    tester,
  ) async {
    final AppHarness harness = AppHarness(
      initialSession: storedSession(
        expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
      ),
      handler: (options) => baseResponse(
        options,
        conversations: <Map<String, dynamic>>[conversationRow()],
      ),
    );
    addTearDown(harness.dispose);
    await harness.pump(tester);
    final MessagesRealtimeOwner owner = harness.dependencies.messagesOwner;
    final GoRouter router = GoRouter.of(tester.element(find.byType(UserShell)));
    int loads() => harness.adapter.requests
        .where(
          (request) =>
              request.path == '/conversations/$conversationId/messages',
        )
        .length;
    expect(owner.isActive, isFalse, reason: 'the home tab needs no socket');

    router.go(AppRoutePaths.messages);
    await tester.pumpAndSettle();
    expect(owner.isActive, isTrue);

    await tester.tap(find.text('Trần Hoàng'));
    await tester.pumpAndSettle();
    expect(owner.isConversationVisible(conversationId), isTrue);
    expect(loads(), 1);

    router.push(AppRoutePaths.about);
    await tester.pumpAndSettle();
    expect(owner.isConversationVisible(conversationId), isFalse);
    expect(owner.isActive, isFalse, reason: 'pushes must arrive again');

    router.pop();
    await tester.pumpAndSettle();
    expect(owner.isConversationVisible(conversationId), isTrue);
    expect(loads(), 2);

    router.pop();
    await tester.pumpAndSettle();
    expect(owner.isConversationVisible(conversationId), isFalse);
    expect(owner.isActive, isTrue, reason: 'the message list is on screen');

    router.go(AppRoutePaths.userHome);
    await tester.pumpAndSettle();
    expect(owner.isActive, isFalse);
  });
}
