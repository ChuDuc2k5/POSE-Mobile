import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pose_mobile/features/property/models/property_filters.dart';

import '../../../support/app_harness.dart';

void main() {
  late AppHarness harness;

  setUp(() {
    harness = AppHarness(initialSession: storedSession());
  });

  tearDown(() {
    harness.dispose();
  });

  Future<void> open(WidgetTester tester, String path, {Object? extra}) async {
    final context = tester.element(find.text('Trang chủ').last);
    GoRouter.of(context).push(path, extra: extra);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'SearchView through the app router shows suggestions and filter access',
    (WidgetTester tester) async {
      await harness.pump(tester);
      await open(tester, '/home/user/search');

      expect(find.text('GỢI Ý'), findsOneWidget);
      expect(find.byTooltip('Bộ lọc'), findsOneWidget);
      await tester.tap(find.byTooltip('Bộ lọc'));
      await tester.pumpAndSettle();
      expect(find.text('Bộ lọc'), findsOneWidget);
      expect(find.text('GIAO DỊCH'), findsOneWidget);
    },
  );

  testWidgets('ResultsView through the app router shows the empty state', (
    WidgetTester tester,
  ) async {
    await harness.pump(tester);
    await open(
      tester,
      '/home/user/results',
      extra: const PropertyFilters(q: 'villa'),
    );

    expect(find.text('Không có sản phẩm phù hợp'), findsOneWidget);
    expect(find.text('Đặt lại bộ lọc'), findsOneWidget);
  });

  testWidgets('Results field returns to SearchView with its query', (
    WidgetTester tester,
  ) async {
    await harness.pump(tester);
    await open(
      tester,
      '/home/user/results',
      extra: const PropertyFilters(q: 'villa'),
    );
    await open(tester, '/home/user/search', extra: 'villa');
    await tester.pumpAndSettle();

    expect(find.text('Tìm "villa"'), findsOneWidget);
  });
}
