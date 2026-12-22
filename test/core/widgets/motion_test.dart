import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/theme/app_colors.dart';
import 'package:pose_mobile/core/widgets/app_field.dart';
import 'package:pose_mobile/core/widgets/entrance.dart';
import 'package:pose_mobile/core/widgets/pressable.dart';
import 'package:pose_mobile/core/widgets/primary_button.dart';
import 'package:pose_mobile/core/widgets/secondary_button.dart';
import 'package:pose_mobile/core/widgets/social_button.dart';
import 'package:pose_mobile/features/auth/views/widgets/brand_tile.dart';
import 'package:pose_mobile/features/auth/views/widgets/field_error.dart';
import 'package:pose_mobile/features/auth/views/widgets/password_strength.dart';
import 'package:pose_mobile/features/auth/views/widgets/round_back_button.dart';
import 'package:pose_mobile/features/auth/views/splash_view.dart';

void main() {
  testWidgets('pressing each button scales, releases, and taps once', (
    WidgetTester tester,
  ) async {
    final Map<Key, int> taps = <Key, int>{};
    void addTap(Key key) => taps[key] = (taps[key] ?? 0) + 1;
    final List<Key> keys = <Key>[
      const ValueKey<String>('primary'),
      const ValueKey<String>('secondary'),
      const ValueKey<String>('social'),
      const ValueKey<String>('back'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              PrimaryButton(
                key: keys[0],
                label: 'Primary',
                onPressed: () => addTap(keys[0]),
              ),
              SecondaryButton(
                key: keys[1],
                label: 'Secondary',
                onPressed: () => addTap(keys[1]),
              ),
              SocialButton(
                key: keys[2],
                provider: 'Google',
                onPressed: () => addTap(keys[2]),
              ),
              RoundBackButton(key: keys[3], onPressed: () => addTap(keys[3])),
            ],
          ),
        ),
      ),
    );

    for (final Key key in keys) {
      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.byKey(key)),
      );
      await tester.pump(const Duration(milliseconds: 120));
      final AnimatedScale scale = tester.widget<AnimatedScale>(
        find.descendant(
          of: find.byKey(key),
          matching: find.byType(AnimatedScale),
        ),
      );
      expect(scale.scale, lessThan(1));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 220));
      expect(
        tester
            .widget<AnimatedScale>(
              find.descendant(
                of: find.byKey(key),
                matching: find.byType(AnimatedScale),
              ),
            )
            .scale,
        1,
      );
      expect(taps[key], 1);
    }
  });

  testWidgets('gesture cancel restores scale without tapping', (
    WidgetTester tester,
  ) async {
    int stateChanges = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Pressable(
          onPressedStateChanged: (_) => stateChanges++,
          child: const ColoredBox(
            key: ValueKey<String>('press-target'),
            color: AppColors.stone,
            child: SizedBox(width: 80, height: 48),
          ),
        ),
      ),
    );
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey<String>('press-target'))),
    );
    await tester.pump(const Duration(milliseconds: 120));
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump(const Duration(milliseconds: 220));
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    await gesture.up();
    expect(stateChanges, 2);
  });

  testWidgets('reduced motion is final immediately and does not scale', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: const MaterialApp(
          home: Pressable(
            child: Entrance(child: SizedBox(width: 80, height: 48)),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byType(Pressable)),
    );
    await tester.pump();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    await gesture.up();
  });

  testWidgets('disabled and loading primary buttons stay flat and muted', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              PrimaryButton(label: 'Disabled', onPressed: null),
              PrimaryButton(label: 'Loading', loading: true, onPressed: _noop),
            ],
          ),
        ),
      ),
    );
    final Finder buttons = find.byType(ElevatedButton);
    final ElevatedButton disabled = tester.widget<ElevatedButton>(
      buttons.at(0),
    );
    final ElevatedButton loading = tester.widget<ElevatedButton>(buttons.at(1));
    expect(
      disabled.style?.backgroundColor?.resolve(<WidgetState>{
        WidgetState.disabled,
      }),
      AppColors.stone,
    );
    expect(
      disabled.style?.foregroundColor?.resolve(<WidgetState>{
        WidgetState.disabled,
      }),
      AppColors.muted,
    );
    expect(
      loading.style?.backgroundColor?.resolve(<WidgetState>{
        WidgetState.disabled,
      }),
      AppColors.accent,
    );
  });

  testWidgets('field errors are live regions and password bars keep gaps', (
    WidgetTester tester,
  ) async {
    final TextEditingController controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              AppField(
                label: 'Email',
                controller: controller,
                error: 'Invalid email',
                icon: Icons.mail,
              ),
              PasswordStrength(password: controller),
              const FieldError('Invalid password'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final String message in <String>[
      'Invalid email',
      'Invalid password',
    ]) {
      expect(
        tester.getSemantics(find.text(message)),
        isSemantics(label: message, isLiveRegion: true),
      );
    }
    expect(
      tester.getTopLeft(find.text('Invalid email')).dx,
      tester.getTopLeft(find.byType(AppField)).dx,
    );
    final Finder bars = find.descendant(
      of: find.byType(PasswordStrength),
      matching: find.byType(DecoratedBox),
    );
    expect(bars, findsNWidgets(4));
    for (int index = 1; index < 4; index++) {
      expect(
        tester.getRect(bars.at(index)).left -
            tester.getRect(bars.at(index - 1)).right,
        closeTo(4, .01),
      );
    }
  });

  testWidgets('brand tile and splash use the TERAVA mark', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: BrandTile()));
    expect(find.bySemanticsLabel('TERAVA'), findsOneWidget);
    expect(find.byType(BrandTile), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: SplashView()));
    expect(find.bySemanticsLabel('TERAVA'), findsOneWidget);
  });

  testWidgets('press state notification is safe across an update', (
    WidgetTester tester,
  ) async {
    bool pressed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Pressable(
          enabled: true,
          onPressedStateChanged: (bool value) => pressed = value,
          child: const ColoredBox(
            color: AppColors.stone,
            child: SizedBox(width: 80, height: 48),
          ),
        ),
      ),
    );
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byType(Pressable)),
    );
    await tester.pump();
    await tester.pumpWidget(
      MaterialApp(
        home: Pressable(
          enabled: false,
          onPressedStateChanged: (bool value) => pressed = value,
          child: const SizedBox(width: 80, height: 48),
        ),
      ),
    );
    expect(pressed, isFalse);
    await tester.pump();
    expect(pressed, isFalse);
    await gesture.up();
  });

  testWidgets('focusing a field keeps its size and its rounded corners', (
    WidgetTester tester,
  ) async {
    final TextEditingController controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: AppField(label: 'Email', controller: controller),
          ),
        ),
      ),
    );
    final Size idle = tester.getSize(find.byType(AppField));
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AppField)), idle);
    expect(
      tester.widget<TextField>(find.byType(TextField)).decoration!.filled,
      isFalse,
    );
  });
}

void _noop() {}
