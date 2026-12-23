import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/widgets/app_sheet.dart';
import 'package:pose_mobile/core/widgets/choice_pill.dart';
import 'package:pose_mobile/core/widgets/hover_lift.dart';
import 'package:pose_mobile/core/widgets/motion_icon_button.dart';
import 'package:pose_mobile/core/widgets/primary_button.dart';
import 'package:pose_mobile/core/widgets/secondary_button.dart';
import 'package:pose_mobile/core/widgets/sub_page_bar.dart';

void main() {
  testWidgets(
    'disabled buttons do not activate and reduced motion does not lift',
    (tester) async {
      int calls = 0;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: PrimaryButton(label: 'Disabled', onPressed: null),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(ElevatedButton));
      expect(calls, 0);
      expect(
        tester
            .widget<AnimatedContainer>(find.byType(AnimatedContainer))
            .transform,
        Matrix4.identity(),
      );
    },
  );

  testWidgets('hover visibly lifts every shared control', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              PrimaryButton(
                key: const ValueKey('primary'),
                label: 'Primary',
                onPressed: () {},
              ),
              SecondaryButton(
                key: const ValueKey('secondary'),
                label: 'Secondary',
                onPressed: () {},
              ),
              MotionIconButton(
                key: const ValueKey('icon'),
                icon: Icons.add,
                label: 'Add',
                onPressed: () {},
              ),
              ChoicePill(
                key: const ValueKey('pill'),
                label: 'Choice',
                onPressed: () {},
              ),
              HoverLift(
                key: const ValueKey('lift'),
                child: const SizedBox(
                  key: ValueKey('lift-child'),
                  width: 80,
                  height: 44,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(mouse.removePointer);
    final List<Finder> targets = <Finder>[
      find.byKey(const ValueKey('primary')),
      find.byKey(const ValueKey('secondary')),
      find.byKey(const ValueKey('icon')),
      find.byKey(const ValueKey('pill')),
      find.byKey(const ValueKey('lift-child')),
    ];
    for (int index = 0; index < targets.length; index++) {
      final Finder target = targets[index];
      final Finder animated = index == 4
          ? find.ancestor(of: target, matching: find.byType(AnimatedContainer))
          : find.descendant(
              of: target,
              matching: find.byType(AnimatedContainer),
            );
      final AnimatedContainer beforeWidget = tester.widget<AnimatedContainer>(
        animated,
      );
      await mouse.moveTo(tester.getCenter(target));
      await tester.pump(const Duration(milliseconds: 220));
      final AnimatedContainer after = tester.widget<AnimatedContainer>(
        animated,
      );
      expect(
        after.transform != beforeWidget.transform ||
            after.decoration != beforeWidget.decoration,
        isTrue,
      );
    }

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                PrimaryButton(
                  key: const ValueKey('primary'),
                  label: 'Primary',
                  onPressed: () {},
                ),
                SecondaryButton(
                  key: const ValueKey('secondary'),
                  label: 'Secondary',
                  onPressed: () {},
                ),
                MotionIconButton(
                  key: const ValueKey('icon'),
                  icon: Icons.add,
                  label: 'Add',
                  onPressed: () {},
                ),
                ChoicePill(
                  key: const ValueKey('pill'),
                  label: 'Choice',
                  onPressed: () {},
                ),
                HoverLift(
                  key: const ValueKey('lift'),
                  child: const SizedBox(
                    key: ValueKey('lift-child'),
                    width: 80,
                    height: 44,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    for (int index = 0; index < targets.length; index++) {
      final Finder target = targets[index];
      final Finder animated = index == 4
          ? find.ancestor(of: target, matching: find.byType(AnimatedContainer))
          : find.descendant(
              of: target,
              matching: find.byType(AnimatedContainer),
            );
      await mouse.moveTo(tester.getCenter(target));
      await tester.pump(const Duration(milliseconds: 220));
      expect(
        tester.widget<AnimatedContainer>(animated).transform ??
            Matrix4.identity(),
        Matrix4.identity(),
      );
    }
  });

  testWidgets('disabling a hovered button clears its lift and never calls it', (
    tester,
  ) async {
    int calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PrimaryButton(
            key: const ValueKey('button'),
            label: 'Button',
            onPressed: () => calls++,
          ),
        ),
      ),
    );
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byKey(const ValueKey('button'))));
    await tester.pump(const Duration(milliseconds: 220));
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PrimaryButton(
            key: ValueKey('button'),
            label: 'Button',
            onPressed: null,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      tester
          .widget<AnimatedContainer>(
            find.descendant(
              of: find.byKey(const ValueKey('button')),
              matching: find.byType(AnimatedContainer),
            ),
          )
          .transform,
      Matrix4.identity(),
    );
    await tester.tap(find.byKey(const ValueKey('button')));
    expect(calls, 0);
  });

  testWidgets('keyboard activation works for every shared button', (
    tester,
  ) async {
    Future<void> check(Widget Function(VoidCallback) build) async {
      int calls = 0;
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: build(() => calls++))),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(calls, 1);
    }

    await check(
      (onPressed) => PrimaryButton(label: 'Primary', onPressed: onPressed),
    );
    await check(
      (onPressed) => SecondaryButton(label: 'Secondary', onPressed: onPressed),
    );
    await check(
      (onPressed) =>
          MotionIconButton(icon: Icons.add, label: 'Add', onPressed: onPressed),
    );
    await check(
      (onPressed) => ChoicePill(label: 'Choice', onPressed: onPressed),
    );
  });

  testWidgets('long pill and sheet stay within the keyboard-safe viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChoicePill(
            label: 'Một nhãn lựa chọn rất dài để kiểm tra xuống dòng',
            onPressed: () {},
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showAppSheet<void>(
                context,
                builder: (_) => const TextField(),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'text');
    await tester.showKeyboard(find.byType(TextField));
    await tester.pump();
    expect(
      tester.getBottomLeft(find.byType(TextField)).dy,
      lessThanOrEqualTo(368),
    );
  });

  testWidgets('subpage title remains centered with a wide trailing widget', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SubPageBar(
            title: 'Title',
            trailing: SizedBox(width: 90, child: Text('Actions')),
          ),
        ),
      ),
    );
    expect(
      tester.getCenter(find.text('Title')).dx,
      closeTo(tester.getCenter(find.byType(Scaffold)).dx, 1),
    );
    expect(find.bySemanticsLabel('Title'), findsOneWidget);
  });
}
