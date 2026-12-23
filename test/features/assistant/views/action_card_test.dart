import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_action_card.dart';

class _RecordingChatController extends ChatController {
  _RecordingChatController()
    : super(AssistantService(ApiClient(Dio(), const AppConfig())));

  int confirms = 0;
  int cancels = 0;
  Completer<void>? pending;

  @override
  Future<void> confirmAction(String actionId) {
    confirms++;
    return pending?.future ?? Future<void>.value();
  }

  @override
  Future<void> cancelAction(String actionId) {
    cancels++;
    return pending?.future ?? Future<void>.value();
  }
}

ChatAction _action({
  ChatActionState state = ChatActionState.pending,
  String? message,
  DateTime? expiresAt,
}) {
  return ChatAction(
    id: 'action-1',
    tool: 'appointment',
    summary: 'Đặt lịch xem căn hộ',
    state: state,
    message: message,
    expiresAt: expiresAt,
  );
}

Future<void> _pumpAction(
  WidgetTester tester,
  _RecordingChatController controller,
  ChatAction action, {
  DateTime Function()? clock,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ChatActionCard(
          action: action,
          controller: controller,
          clock: clock,
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('1 pending action offers confirm and cancel', (tester) async {
    final _RecordingChatController controller = _RecordingChatController();
    await _pumpAction(tester, controller, _action());
    expect(find.text('Xác nhận'), findsOneWidget);
    expect(find.text('Huỷ'), findsOneWidget);
  });

  testWidgets('2 confirm sends one confirm request', (tester) async {
    final _RecordingChatController controller = _RecordingChatController();
    await _pumpAction(tester, controller, _action());
    await tester.tap(find.text('Xác nhận'));
    expect(controller.confirms, 1);
    expect(controller.cancels, 0);
  });

  testWidgets('3 cancel sends one cancel request', (tester) async {
    final _RecordingChatController controller = _RecordingChatController();
    await _pumpAction(tester, controller, _action());
    await tester.tap(find.text('Huỷ'));
    expect(controller.confirms, 0);
    expect(controller.cancels, 1);
  });

  testWidgets('4 double tapping confirm makes one request', (tester) async {
    final _RecordingChatController controller = _RecordingChatController();
    controller.pending = Completer<void>();
    await _pumpAction(tester, controller, _action());
    await tester.tap(find.text('Xác nhận'));
    await tester.tap(find.text('Xác nhận'));
    expect(controller.confirms, 1);
    controller.pending!.complete();
  });

  testWidgets('5 spinner is inside the pressed confirm button', (tester) async {
    final _RecordingChatController controller = _RecordingChatController();
    controller.pending = Completer<void>();
    await _pumpAction(tester, controller, _action());
    await tester.tap(find.text('Xác nhận'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    controller.pending!.complete();
  });

  testWidgets('6 failed action offers both actions and server message', (
    tester,
  ) async {
    final _RecordingChatController controller = _RecordingChatController();
    await _pumpAction(
      tester,
      controller,
      _action(state: ChatActionState.failed, message: 'Máy chủ bận.'),
    );
    expect(
      find.text('Chưa thực hiện được. Vui lòng thử lại.\nMáy chủ bận.'),
      findsOneWidget,
    );
    expect(find.text('Xác nhận'), findsOneWidget);
    expect(find.text('Huỷ'), findsOneWidget);
  });

  testWidgets('7 failed cancel retries cancel, not confirm', (tester) async {
    final _RecordingChatController controller = _RecordingChatController();
    await _pumpAction(
      tester,
      controller,
      _action(state: ChatActionState.failed, message: 'Không thể huỷ.'),
    );
    await tester.tap(find.text('Huỷ'));
    expect(controller.cancels, 1);
    expect(controller.confirms, 0);
  });

  testWidgets('8 confirmed state shows its server message', (tester) async {
    final _RecordingChatController controller = _RecordingChatController();
    await _pumpAction(
      tester,
      controller,
      _action(state: ChatActionState.confirmed, message: 'Đã tạo lịch.'),
    );
    expect(find.text('Đã tạo lịch.'), findsOneWidget);
    expect(find.text('Xác nhận'), findsNothing);
  });

  testWidgets('9 cancelled state is final and shows its message', (
    tester,
  ) async {
    final _RecordingChatController controller = _RecordingChatController();
    await _pumpAction(
      tester,
      controller,
      _action(
        state: ChatActionState.cancelled,
        message: 'Đã huỷ theo yêu cầu.',
      ),
    );
    expect(find.text('Đã huỷ theo yêu cầu.'), findsOneWidget);
    expect(find.text('Huỷ'), findsNothing);
  });

  testWidgets('10 expired action has no buttons', (tester) async {
    final _RecordingChatController controller = _RecordingChatController();
    await _pumpAction(
      tester,
      controller,
      _action(expiresAt: DateTime.utc(2020)),
      clock: () => DateTime.utc(2026),
    );
    expect(find.text('Yêu cầu đã hết hạn'), findsOneWidget);
    expect(find.text('Xác nhận'), findsNothing);
    expect(find.text('Huỷ'), findsNothing);
  });

  testWidgets('12 pending summary remains visible while working', (
    tester,
  ) async {
    final _RecordingChatController controller = _RecordingChatController();
    controller.pending = Completer<void>();
    await _pumpAction(tester, controller, _action());
    await tester.tap(find.text('Xác nhận'));
    await tester.pump();
    expect(find.text('Đặt lịch xem căn hộ'), findsOneWidget);
    controller.pending!.complete();
  });

  testWidgets('14 working action does not expire past its deadline', (
    tester,
  ) async {
    final _RecordingChatController controller = _RecordingChatController();
    await _pumpAction(
      tester,
      controller,
      _action(state: ChatActionState.working, expiresAt: DateTime.utc(2020)),
      clock: () => DateTime.utc(2026),
    );
    expect(find.text('Yêu cầu đã hết hạn'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('16 failed action retries the selected operation', (
    tester,
  ) async {
    final _RecordingChatController controller = _RecordingChatController();
    await _pumpAction(
      tester,
      controller,
      _action(state: ChatActionState.failed),
    );
    await tester.tap(find.text('Xác nhận'));
    expect(controller.confirms, 1);
    expect(controller.cancels, 0);
  });
}
