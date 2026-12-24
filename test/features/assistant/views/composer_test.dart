import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_composer.dart';

import 'test_doubles.dart';

void main() {
  testWidgets('whitespace only cannot send', (WidgetTester tester) async {
    final TestChatController chat = TestChatController();
    await _pump(tester, chat);
    await tester.enterText(find.byType(TextField), '   \n');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Gửi tin nhắn'));
    expect(chat.sent, isEmpty);
  });

  testWidgets('sends the exact entered text', (WidgetTester tester) async {
    final TestChatController chat = TestChatController();
    await _pump(tester, chat);
    await tester.enterText(find.byType(TextField), '  Căn hộ  ');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Gửi tin nhắn'));
    expect(chat.sent, <String>['  Căn hộ  ']);
  });

  testWidgets('hardware enter sends', (WidgetTester tester) async {
    final TestChatController chat = TestChatController();
    await _pump(tester, chat);
    await tester.enterText(find.byType(TextField), 'Gửi');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(chat.sent, <String>['Gửi']);
  });

  testWidgets('shift enter inserts a newline', (WidgetTester tester) async {
    final TestChatController chat = TestChatController();
    await _pump(tester, chat);
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Dòng một');
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
    expect(chat.sent, isEmpty);
  });

  testWidgets('busy shows stop and records stop', (WidgetTester tester) async {
    final TestChatController chat = TestChatController(testBusy: true);
    await _pump(tester, chat);
    await tester.tap(find.bySemanticsLabel('Dừng trả lời'));
    expect(chat.stopCalls, 1);
  });

  testWidgets('text remains usable while busy', (WidgetTester tester) async {
    final TestChatController chat = TestChatController(testBusy: true);
    await _pump(tester, chat);
    await tester.enterText(find.byType(TextField), 'Tin nhắn tiếp theo');
    expect(find.text('Tin nhắn tiếp theo'), findsOneWidget);
  });

  testWidgets('shows the counter at 1800 characters', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController();
    await _pump(tester, chat);
    await tester.enterText(
      find.byType(TextField),
      List<String>.filled(1800, 'a').join(),
    );
    await tester.pump();
    expect(find.text('1800/2000'), findsOneWidget);
  });

  testWidgets('2000 characters are allowed and show the limit note', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController();
    await _pump(tester, chat);
    await tester.enterText(
      find.byType(TextField),
      List<String>.filled(2000, 'a').join(),
    );
    await tester.pump();
    expect(find.text('2000/2000'), findsOneWidget);
    expect(find.text('Tin nhắn tối đa 2.000 ký tự.'), findsOneWidget);
  });

  testWidgets('exactly 2000 characters still sends', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController();
    await _pump(tester, chat);
    final String value = List<String>.filled(2000, 'a').join();
    await tester.enterText(find.byType(TextField), value);
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Gửi tin nhắn'));
    expect(chat.sent, <String>[value]);
  });

  testWidgets('empty composer does not send', (WidgetTester tester) async {
    final TestChatController chat = TestChatController();
    await _pump(tester, chat);
    await tester.tap(find.bySemanticsLabel('Gửi tin nhắn'));
    expect(chat.sent, isEmpty);
  });

  testWidgets('typing updates the counter after the limit threshold', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController();
    await _pump(tester, chat);
    await tester.enterText(
      find.byType(TextField),
      List<String>.filled(1999, 'b').join(),
    );
    await tester.pump();
    expect(find.text('1999/2000'), findsOneWidget);
  });

  testWidgets('numpad enter sends a message', (WidgetTester tester) async {
    final TestChatController chat = TestChatController();
    await _pump(tester, chat);
    await tester.enterText(find.byType(TextField), 'Numpad');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
    expect(chat.sent, <String>['Numpad']);
  });

  testWidgets('busy composer keeps stop as the only action', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController(testBusy: true);
    await _pump(tester, chat);
    expect(find.bySemanticsLabel('Dừng trả lời'), findsOneWidget);
    expect(find.bySemanticsLabel('Gửi tin nhắn'), findsNothing);
  });

  testWidgets('text can be sent again after the first send', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController();
    await _pump(tester, chat);
    await tester.enterText(find.byType(TextField), 'Một');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Gửi tin nhắn'));
    await tester.enterText(find.byType(TextField), 'Hai');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Gửi tin nhắn'));
    expect(chat.sent, <String>['Một', 'Hai']);
  });

  testWidgets('the composer keeps the text field at the character limit', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController();
    await _pump(tester, chat);
    await tester.enterText(
      find.byType(TextField),
      List<String>.filled(2001, 'a').join(),
    );
    await tester.pump();
    expect(find.text('2000/2000'), findsOneWidget);
  });

  testWidgets('send action is disabled while the field is empty', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController();
    await _pump(tester, chat);
    final Finder send = find.bySemanticsLabel('Gửi tin nhắn');
    expect(send, findsOneWidget);
    await tester.tap(send);
    expect(chat.sent, isEmpty);
  });

  testWidgets('voice action remains available when idle', (
    WidgetTester tester,
  ) async {
    await _pump(tester, TestChatController());
    expect(find.bySemanticsLabel('Mở nhập bằng giọng nói'), findsOneWidget);
  });
}

Future<void> _pump(WidgetTester tester, TestChatController chat) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: ChatComposer(controller: chat)),
    ),
  );
  await tester.pump();
}
