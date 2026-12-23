import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/widgets/link_button.dart';
import 'package:pose_mobile/features/assistant/views/utils/chat_text.dart';

void main() {
  testWidgets('renders bold text', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ChatText(text: '**Đậm**')),
      ),
    );
    expect(find.text('Đậm'), findsOneWidget);
  });

  testWidgets('keeps unfinished bold markdown literal', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ChatText(text: '**chưa xong')),
      ),
    );
    expect(find.text('**chưa xong'), findsOneWidget);
  });

  testWidgets('keeps an unfinished citation literal', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ChatText(text: 'Nguồn [1')),
      ),
    );
    expect(find.text('Nguồn [1'), findsOneWidget);
  });

  testWidgets('renders adjacent citations independently', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ChatText(
            text: '[1][2]',
            citationNumbers: <int>{1, 2},
            onCitation: _noop,
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Xem căn số 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Xem căn số 2'), findsOneWidget);
  });

  testWidgets('citation without a card stays plain', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ChatText(text: 'Nguồn [1]')),
      ),
    );
    expect(find.text('Nguồn [1]'), findsOneWidget);
  });

  testWidgets('citation callback receives its number', (
    WidgetTester tester,
  ) async {
    int? number;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatText(
            text: '[1]',
            citationNumbers: const <int>{1},
            onCitation: (int value) => number = value,
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Xem căn số 1'));
    expect(number, 1);
  });

  testWidgets('line breaks do not disappear', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ChatListText(text: 'Dòng một\nDòng hai')),
      ),
    );
    expect(find.text('Dòng một'), findsOneWidget);
    expect(find.text('Dòng hai'), findsOneWidget);
  });

  testWidgets('plain links are not made tappable', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ChatText(text: 'https://example.com')),
      ),
    );
    expect(find.byType(LinkButton), findsNothing);
  });

  testWidgets('citation hit target is larger than the visible pill', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatText(
            text: '[1]',
            citationNumbers: const <int>{1},
            onCitation: _noop,
          ),
        ),
      ),
    );
    expect(tester.getSize(find.bySemanticsLabel('Xem căn số 1')).width, 44);
  });

  testWidgets('whole-message long press shows one copy confirmation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ChatListText(text: '**Nha**\nHai')),
      ),
    );
    await tester.longPress(find.byType(ChatListText));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Đã sao chép'), findsOneWidget);
  });

  testWidgets('citation markdown stays visible when it has no source card', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ChatListText(text: 'Nguồn [7]')),
      ),
    );
    expect(find.text('Nguồn [7]'), findsOneWidget);
  });
}

void _noop(int _) {}
