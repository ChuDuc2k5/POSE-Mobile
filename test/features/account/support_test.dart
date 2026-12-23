import 'package:flutter_test/flutter_test.dart';

import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/router/app_routes.dart';
import 'package:pose_mobile/features/account/views/support_view.dart';
import 'package:pose_mobile/features/account/views/widgets/support_card.dart';
import 'package:pose_mobile/features/account/views/widgets/support_faq_item.dart';
import 'package:pose_mobile/core/widgets/link_button.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';
import 'package:pose_mobile/features/auth/models/role.dart';

import '../../support/app_harness.dart';

Widget _app(AppHarness harness, Widget child) {
  return MaterialApp(
    home: ChangeNotifierProvider<SessionController>.value(
      value: harness.sessions,
      child: child,
    ),
  );
}

void main() {
  testWidgets('user support shows both assistant actions', (tester) async {
    final AppHarness harness = AppHarness();
    await harness.sessions.setSession(storedSession(role: UserRole.user));
    await tester.pumpWidget(_app(harness, const SupportView()));
    expect(find.text('Hỏi Trợ lý AI'), findsOneWidget);
    expect(find.text('Gặp chuyên viên'), findsOneWidget);
    expect(find.text('Mở trang TERAVA'), findsNothing);
    harness.dispose();
  });

  testWidgets(
    'sales support hides user actions and opens the TERAVA web page',
    (tester) async {
      final AppHarness harness = AppHarness();
      await harness.sessions.setSession(storedSession(role: UserRole.sales));
      await tester.pumpWidget(
        _app(
          harness,
          const SupportView(
            config: AppConfig(webBaseUrlOverride: 'https://example.test'),
          ),
        ),
      );
      expect(find.text('Mở trang TERAVA'), findsOneWidget);
      expect(find.text('Hỏi Trợ lý AI'), findsNothing);
      await tester.tap(find.text('Mở trang TERAVA'));
      await tester.pump();
      expect(harness.urlLauncher.launchedUrls, <String>[
        'https://example.test/',
      ]);
      harness.dispose();
    },
  );

  testWidgets('support FAQ opens only one answer at a time', (tester) async {
    final AppHarness harness = AppHarness();
    await harness.sessions.setSession(storedSession());
    await tester.pumpWidget(_app(harness, const SupportView()));
    await tester.tap(find.text('Đặt lịch xem nhà'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Bạn có thể đặt lịch từ trang thông tin bất động sản hoặc trong Trợ lý AI.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Đổi mật khẩu'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Bạn có thể đặt lịch từ trang thông tin bất động sản hoặc trong Trợ lý AI.',
      ),
      findsNothing,
    );
    expect(
      find.text('Mở trang đổi mật khẩu để nhận liên kết qua email.'),
      findsOneWidget,
    );
    harness.dispose();
  });

  testWidgets('support FAQ exposes expanded semantics', (tester) async {
    final AppHarness harness = AppHarness();
    await harness.sessions.setSession(storedSession());
    await tester.pumpWidget(_app(harness, const SupportView()));
    final SemanticsHandle handle = tester.ensureSemantics();
    await tester.tap(find.text('Bảo mật thông tin'));
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(find.text('Bảo mật thông tin'))
          .flagsCollection
          .isExpanded,
      equals(ui.Tristate.isTrue),
    );
    handle.dispose();
    harness.dispose();
  });

  testWidgets('support fits at 320 px with 1.3 text scale', (tester) async {
    final AppHarness harness = AppHarness();
    await harness.sessions.setSession(storedSession());
    await tester.pumpWidget(
      _app(
        harness,
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: const SizedBox(width: 320, height: 640, child: SupportView()),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    harness.dispose();
  });

  testWidgets('support assistant cards switch to the assistant route', (
    tester,
  ) async {
    final AppHarness harness = AppHarness();
    await harness.sessions.setSession(storedSession());
    final GoRouter router = GoRouter(
      initialLocation: AppRoutePaths.support,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutePaths.support,
          builder: (_, _) => ChangeNotifierProvider.value(
            value: harness.sessions,
            child: const SupportView(),
          ),
        ),
        GoRoute(
          path: AppRoutePaths.assistant,
          builder: (_, _) => const Scaffold(body: Text('assistant route')),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.byType(SupportCard).first);
    await tester.pumpAndSettle();
    expect(find.text('assistant route'), findsOneWidget);
    router.dispose();
    harness.dispose();
  });

  testWidgets('support FAQ links route to privacy and password pages', (
    tester,
  ) async {
    final AppHarness harness = AppHarness();
    await harness.sessions.setSession(storedSession());
    final GoRouter router = GoRouter(
      initialLocation: AppRoutePaths.support,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutePaths.support,
          builder: (_, _) => ChangeNotifierProvider.value(
            value: harness.sessions,
            child: const SupportView(),
          ),
        ),
        GoRoute(
          path: AppRoutePaths.privacy,
          builder: (_, _) => const Scaffold(body: Text('privacy route')),
        ),
        GoRoute(
          path: AppRoutePaths.password,
          builder: (_, _) => const Scaffold(body: Text('password route')),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.byType(SupportFaqItem).at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(LinkButton).first);
    await tester.pumpAndSettle();
    expect(find.text('privacy route'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SupportFaqItem).at(3));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(LinkButton).first);
    await tester.pumpAndSettle();
    expect(find.text('password route'), findsOneWidget);
    router.dispose();
    harness.dispose();
  });
}
