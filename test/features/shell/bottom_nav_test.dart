import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/shell/views/widgets/bottom_nav.dart';

void main() {
  testWidgets('bottom bar selects every tab and raised AI circle is tappable', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final List<int> selected = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: BottomNav(index: 0, onSelected: selected.add),
        ),
      ),
    );
    for (final String label in <String>[
      'Trang chủ',
      'Thông báo',
      'Trợ lý AI',
      'Tin nhắn',
      'Tài khoản',
    ]) {
      await tester.tap(find.text(label).last);
    }
    expect(selected, <int>[0, 1, 2, 3, 4]);
    expect(find.text('Trợ lý AI'), findsOneWidget);
    final Offset center = tester.getTopLeft(find.byType(BottomNav));
    final double middle = tester.getSize(find.byType(BottomNav)).width / 2;
    await tester.tapAt(center + Offset(middle, 6));
    expect(selected.last, 2);
    expect(selected, hasLength(6));
    expect(
      tester.getSize(find.byType(BottomNav)).height,
      BottomNav.barHeight + BottomNav.raise,
    );
    semantics.dispose();
  });

  testWidgets('labels do not overflow at 320 px and scale 1.3', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          bottomNavigationBar: BottomNav(index: 0, onSelected: _noop),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('bottom nav hover, keyboard activation, and semantics work', (
    tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final List<int> selected = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: BottomNav(index: 0, onSelected: selected.add),
        ),
      ),
    );
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('Trang chủ')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale).first).scale,
      greaterThan(1),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(selected, isNotEmpty);
    expect(
      tester.getSemantics(find.text('Trang chủ')),
      isSemantics(hasTapAction: true, isSelected: true, label: 'Trang chủ'),
    );
    semantics.dispose();
  });

  testWidgets(
    'notification and message badges show values, 9+, and hide zero',
    (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: BottomNav(
              index: 0,
              badges: const <int, int?>{1: 3, 3: 12, 4: 0},
              onSelected: _noop,
            ),
          ),
        ),
      );
      expect(find.text('3'), findsOneWidget);
      expect(find.text('9+'), findsOneWidget);
      expect(find.text('0'), findsNothing);
      expect(
        tester.getSemantics(
          find.byKey(const ValueKey<String>('bottom-nav-item-1')),
        ),
        isSemantics(label: 'Thông báo, 3 chưa đọc', hasTapAction: true),
      );
      expect(
        tester.getSemantics(
          find.byKey(const ValueKey<String>('bottom-nav-item-3')),
        ),
        isSemantics(label: 'Tin nhắn, 9+ chưa đọc', hasTapAction: true),
      );
      semantics.dispose();
    },
  );
}

void _noop(int _) {}
