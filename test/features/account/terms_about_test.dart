import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/features/account/views/about_view.dart';
import 'package:pose_mobile/features/account/views/terms_view.dart';
import 'package:pose_mobile/core/widgets/choice_pill.dart';
import 'package:pose_mobile/features/account/views/widgets/terms_content.dart';

import '../../support/app_harness.dart';

const List<TermsEntry> _webTerms = <TermsEntry>[
  TermsEntry(
    title: 'Phạm vi sử dụng',
    body: 'TERAVA là phần mềm quản lý thông tin bất động sản, tài khoản khách hàng và không gian làm việc của đội ngũ tư vấn. Các công cụ được cung cấp theo vai trò và phạm vi truy cập của tài khoản. Thông tin sản phẩm hỗ trợ việc tìm hiểu và tư vấn; việc tạo tài khoản hoặc cập nhật trạng thái sản phẩm không xác lập giao dịch mua bán.',
  ),
  TermsEntry(
    title: 'Tài khoản và dữ liệu',
    body: 'Khi đăng ký, bạn cung cấp tên hiển thị, email, mật khẩu và chấp thuận điều khoản. Email được sử dụng để xác minh tài khoản và hỗ trợ khôi phục mật khẩu. Cookie phiên phục vụ đăng nhập và kiểm soát quyền truy cập. Bạn có trách nhiệm bảo vệ mật khẩu, cung cấp thông tin phù hợp và chỉ sử dụng dữ liệu mà bạn có quyền xử lý.',
  ),
];

const List<TermsEntry> _webPrivacy = <TermsEntry>[
  TermsEntry(
    title: 'Liên hệ và quyền lựa chọn',
    body: 'Đăng ký tài khoản không đồng nghĩa với đồng ý nhận cuộc gọi tư vấn hoặc ghi âm. Việc liên hệ, xử lý hội thoại và ghi âm cần có thông báo và lựa chọn đồng ý riêng theo mục đích sử dụng.',
  ),
  TermsEntry(
    title: 'Quản lý thông tin cá nhân',
    body: 'Bạn có thể xem và cập nhật tên, số liên hệ, ảnh đại diện và tùy chọn thông báo trong trang hồ sơ. Khi cần hỗ trợ truy cập hoặc yêu cầu xử lý dữ liệu, liên hệ quản trị viên phụ trách đơn vị đang sử dụng TERAVA.',
  ),
];

Widget _app(Widget child) => MaterialApp(home: child);

void main() {
  testWidgets('terms includes every sentence from the web terms page', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const TermsView()));
    for (final TermsEntry entry in _webTerms) {
      expect(find.text(entry.title), findsWidgets);
      expect(find.text(entry.body), findsOneWidget);
    }
    expect(find.text('MỤC LỤC'), findsOneWidget);
    expect(find.text('Cập nhật ngày 05/10/2026'), findsOneWidget);

    await tester.tap(find.byType(ChoicePill).at(1));
    await tester.pumpAndSettle();
    for (final TermsEntry entry in _webPrivacy) {
      expect(find.text(entry.title), findsWidgets);
      expect(find.text(entry.body), findsOneWidget);
    }
  });

  testWidgets('terms table of contents changes the scroll position', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const SizedBox(width: 320, height: 300, child: TermsView())),
    );
    await tester.pumpAndSettle();
    final ScrollableState scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    final double before = scrollable.position.pixels;
    await tester.tap(find.text(_webTerms[1].title).first);
    await tester.pumpAndSettle();
    expect(scrollable.position.pixels, greaterThan(before));
    expect(find.text(_webTerms[1].title), findsWidgets);
  });

  testWidgets('terms route query opens the privacy tab', (tester) async {
    final GoRouter router = GoRouter(
      initialLocation: '/account/terms?tab=privacy',
      routes: <RouteBase>[
        GoRoute(path: '/account/terms', builder: (_, _) => const TermsView()),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text(_webPrivacy[0].body), findsOneWidget);
    expect(find.text(_webTerms[0].body), findsNothing);
    router.dispose();
  });

  testWidgets('terms swipes between tabs', (tester) async {
    await tester.pumpWidget(_app(const TermsView()));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey<String>('terms-content-switcher')),
      const Offset(-300, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text(_webPrivacy[0].body), findsOneWidget);
    expect(find.text(_webTerms[0].body), findsNothing);
  });

  testWidgets('terms survives quick switching back and forth', (tester) async {
    await tester.pumpWidget(_app(const TermsView()));
    await tester.pumpAndSettle();
    for (final int tab in <int>[1, 0, 1, 0]) {
      await tester.tap(find.byType(ChoicePill).at(tab));
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
    expect(find.text(_webTerms[0].body), findsOneWidget);
    expect(find.text(_webPrivacy[0].body), findsNothing);
  });

  testWidgets('terms opens the configured web URL', (tester) async {
    final AppHarness harness = AppHarness();
    await tester.pumpWidget(
      _app(
        const TermsView(
          config: AppConfig(webBaseUrlOverride: 'https://example.test'),
        ),
      ),
    );
    await tester.tap(find.text('Mở bản trên web'));
    await tester.pump();
    expect(harness.urlLauncher.launchedUrls, <String>[
      'https://example.test/terms',
    ]);
    harness.dispose();
  });

  testWidgets('terms shows a message when the web URL cannot open', (
    tester,
  ) async {
    final AppHarness harness = AppHarness();
    harness.urlLauncher.launchResult = false;
    await tester.pumpWidget(_app(const TermsView()));
    await tester.tap(find.text('Mở bản trên web'));
    await tester.pump();
    expect(find.text('Không thể mở điều khoản trên web.'), findsOneWidget);
    harness.dispose();
  });

  testWidgets('about shows the TERAVA brand tile and version', (tester) async {
    await tester.pumpWidget(_app(const AboutView()));
    expect(find.text('T'), findsOneWidget);
    expect(find.text('TERAVA'), findsOneWidget);
    expect(find.text('PHIÊN BẢN 1.0.0'), findsOneWidget);
    expect(
      find.text(
        'TERAVA giúp bạn quản lý thông tin bất động sản, tài khoản và trao đổi với đội ngũ tư vấn.',
      ),
      findsOneWidget,
    );
    expect(find.text('Facebook'), findsNothing);
    expect(find.text('Zalo'), findsNothing);
  });

  testWidgets('about website row uses AppConfig', (tester) async {
    final AppHarness harness = AppHarness();
    await tester.pumpWidget(
      _app(
        const AboutView(
          config: AppConfig(webBaseUrlOverride: 'https://example.test'),
        ),
      ),
    );
    await tester.tap(find.text('Website'));
    await tester.pump();
    expect(harness.urlLauncher.launchedUrls, <String>['https://example.test/']);
    harness.dispose();
  });

  testWidgets('terms fits at 320 px with 1.3 text scale', (tester) async {
    await tester.pumpWidget(
      _app(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: const SizedBox(width: 320, height: 640, child: TermsView()),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('about fits at 320 px with 1.3 text scale', (tester) async {
    await tester.pumpWidget(
      _app(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: const SizedBox(width: 320, height: 640, child: AboutView()),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
