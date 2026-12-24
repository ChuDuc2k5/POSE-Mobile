import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/router/app_routes.dart';
import 'package:pose_mobile/features/messages/views/messages_view.dart';
import 'package:pose_mobile/features/messages/views/start_conversation.dart';
import 'package:pose_mobile/features/shell/views/user_shell.dart';

import '../../support/app_harness.dart';

void main() {
  testWidgets('double start posts once and NO_SALES shows specific error', (
    tester,
  ) async {
    final Completer<ResponseBody> pending = Completer<ResponseBody>();
    final AppHarness harness = AppHarness(
      initialSession: storedSession(
        expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
      ),
      handler: (request) async {
        if (request.path == '/conversations' && request.method == 'POST') {
          return pending.future;
        }
        if (request.path == '/conversations') {
          return jsonResponse(<String, dynamic>{
            'items': <dynamic>[],
            'nextCursor': null,
          });
        }
        if (request.path == '/conversations/unread-count') {
          return jsonResponse(<String, dynamic>{'total': 0});
        }
        if (request.path == '/notifications') {
          return jsonResponse(<String, dynamic>{
            'items': <dynamic>[],
            'nextCursor': null,
            'unreadCount': 0,
          });
        }
        if (request.path == '/mobile/catalog/home') {
          return jsonResponse(<String, dynamic>{
            'total': 0,
            'types': <dynamic>[],
            'projects': <dynamic>[],
            'latest': <dynamic>[],
            'rent': <dynamic>[],
          });
        }
        return jsonResponse(<String, dynamic>{});
      },
    );
    addTearDown(harness.dispose);
    await harness.pump(tester);
    GoRouter.of(tester.element(find.byType(UserShell)))
        .go(AppRoutePaths.messages);
    await tester.pumpAndSettle();
    final BuildContext context = tester.element(find.byType(MessagesView));
    unawaited(startConversation(context, propertyId: 'p1'));
    unawaited(startConversation(context, propertyId: 'p1'));
    await tester.pump();
    pending.complete(
      jsonResponse(<String, dynamic>{
        'code': 'NO_SALES',
        'message': 'No sales',
      }, statusCode: 409),
    );
    await tester.pumpAndSettle();
    final List<RequestOptions> posts = harness.adapter.requests
        .where(
          (request) =>
              request.path == '/conversations' && request.method == 'POST',
        )
        .toList();
    expect(posts, hasLength(1));
    expect(posts.single.data, <String, dynamic>{'propertyId': 'p1'});
    expect(
      find.text('Hiện chưa có chuyên viên phù hợp. Vui lòng thử lại sau.'),
      findsOneWidget,
    );
  });
}
