import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/app/app.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_composer.dart';
import 'package:pose_mobile/features/shell/views/widgets/bottom_nav.dart';

import '../../support/app_harness.dart';

void main() {
  for (final Size size in <Size>[const Size(320, 568), const Size(390, 844)]) {
    testWidgets('composer sits on the tab bar and on the keyboard at $size', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 20);
      addTearDown(tester.view.reset);
      final AppHarness harness = AppHarness(initialSession: storedSession());
      addTearDown(harness.dispose);
      await harness.sessions.restore();
      await tester.pumpWidget(TeravaApp(dependencies: harness.dependencies));
      await _settle(tester);
      await tester.tap(find.byKey(const ValueKey<String>('bottom-nav-item-2')));
      await _settle(tester);
      double bottom() => tester.getBottomLeft(find.byType(ChatComposer)).dy;
      expect(
        tester.getTopLeft(find.byType(BottomNav)).dy - bottom(),
        inInclusiveRange(0, 12),
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      tester.view.padding = const FakeViewPadding(top: 24);
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(size.height - 260 - bottom(), inInclusiveRange(0, 12));
      // In a conversation the tab bar is hidden: stay clear of the system strip.
      tester.view.viewInsets = FakeViewPadding.zero;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
      unawaited(harness.dependencies.chat.send('Căn hộ Quận 7'));
      await _settle(tester);
      expect(find.byType(BottomNav), findsNothing);
      expect(size.height - 20 - bottom(), inInclusiveRange(0, 12));
    });
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (int step = 0; step < 12; step++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
