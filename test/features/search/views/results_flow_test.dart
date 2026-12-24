import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/property/models/project_summary.dart';
import 'package:pose_mobile/features/property/models/property.dart';
import 'package:pose_mobile/features/property/models/property_filters.dart';
import 'package:pose_mobile/features/property/views/widgets/property_card.dart';
import 'package:pose_mobile/features/search/views/results_view.dart';
import 'package:pose_mobile/features/search/views/search_view.dart';

import '../../../support/app_harness.dart';

const String _searchPath = '/mobile/catalog/search';

Map<String, dynamic> _item(int index) {
  return <String, dynamic>{
    'id': 'p$index',
    'code': 'P-$index',
    'name':
        'Căn hộ số $index có tên rất dài để kiểm tra việc cắt chữ trên màn nhỏ',
    'location': 'Phường Tân Hưng, Quận 7, Thành phố Hồ Chí Minh',
    'property_type': 'Apartment',
    'transaction_type': 'Sale',
    'price': index.isEven ? 4850000000 : null,
    'currency': 'VND',
    'area': 73.5,
    'bedrooms': 2,
    'bathrooms': 2,
    'direction': 'Đông Nam',
    'availability': 'Available',
  };
}

ResponseBody _page(RequestOptions request, {int total = 30}) {
  final int page = int.parse('${request.queryParameters['page'] ?? 1}');
  final int size = int.parse('${request.queryParameters['pageSize'] ?? 12}');
  final int start = (page - 1) * size;
  final int count = (total - start).clamp(0, size);
  return jsonResponse(<String, dynamic>{
    'items': List<Map<String, dynamic>>.generate(
      count,
      (int index) => _item(start + index),
    ),
    'total': total,
    'page': page,
    'pageSize': size,
  });
}

const Map<String, dynamic> _feed = <String, dynamic>{
  'total': 532,
  'types': <dynamic>[],
  'projects': <dynamic>[
    <String, dynamic>{
      'id': 'vinhomes-grand-park',
      'name': 'Vinhomes Grand Park',
      'area': 'Phường Long Bình',
      'total': 26,
    },
  ],
  'latest': <dynamic>[],
  'rent': <dynamic>[],
};

void main() {
  late AppHarness harness;
  Future<ResponseBody> Function(RequestOptions request)? onSearch;

  setUp(() {
    onSearch = null;
    harness = AppHarness(
      initialSession: storedSession(),
      handler: (RequestOptions request) async {
        return switch (request.path) {
          _searchPath => await (onSearch?.call(request) ?? _page(request)),
          '/mobile/catalog/home' => jsonResponse(_feed),
          '/mobile/catalog/suggest' => jsonResponse(<String, dynamic>{
            'projects': _feed['projects'],
            'areas': <dynamic>[
              <String, dynamic>{'name': 'Quận 7', 'total': 25},
            ],
            'properties': <dynamic>[_item(1)],
          }),
          '/customer/favorites/status' => jsonResponse(<String, dynamic>{
            'ids': <String>[],
          }),
          _ => jsonResponse(<String, dynamic>{}),
        };
      },
    );
  });

  tearDown(() => harness.dispose());

  List<RequestOptions> searches({int? pageSize = 12}) {
    return harness.adapter.requests.where((RequestOptions request) {
      return request.path == _searchPath &&
          (pageSize == null ||
              '${request.queryParameters['pageSize']}' == '$pageSize');
    }).toList();
  }

  Future<void> open(WidgetTester tester, String path, {Object? extra}) async {
    final BuildContext context = tester.element(find.text('Trang chủ').last);
    GoRouter.of(context).push(path, extra: extra);
    await tester.pumpAndSettle();
  }

  Future<void> results(WidgetTester tester, PropertyFilters filters) async {
    await harness.pump(tester);
    await open(tester, '/home/user/results', extra: filters);
  }

  void useSize(WidgetTester tester, Size size, double scale) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Finder inResults(Finder finder) {
    return find.descendant(of: find.byType(ResultsView), matching: finder);
  }

  testWidgets('chips are readable and removing one searches again', (
    WidgetTester tester,
  ) async {
    await results(
      tester,
      const PropertyFilters(
        q: 'căn hộ',
        project: ProjectSummary(
          id: 'vinhomes-grand-park',
          name: 'Vinhomes Grand Park',
        ),
        transaction: TransactionType.sale,
        maxPrice: 3000000000,
      ),
    );

    expect(find.text('Vinhomes Grand Park'), findsOneWidget);
    expect(find.text('vinhomes-grand-park'), findsNothing);
    expect(find.text('Phù hợp nhất'), findsOneWidget);
    final Map<String, dynamic> first = searches().last.queryParameters;
    expect(first['q'], 'căn hộ');
    expect(first['project'], 'vinhomes-grand-park');
    expect('${first['maxPrice']}', '3000000000');

    final Finder chip = find.widgetWithText(InputChip, 'căn hộ');
    tester.widget<InputChip>(chip).onDeleted!();
    await tester.pumpAndSettle();

    expect(searches(), hasLength(2));
    expect(searches().last.queryParameters.containsKey('q'), isFalse);
    expect(find.text('Mới cập nhật'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(inResults(find.byType(TextField)))
          .controller!
          .text,
      isEmpty,
    );
  });

  testWidgets('loads each page once and stops at the end', (
    WidgetTester tester,
  ) async {
    await results(tester, const PropertyFilters());
    for (int i = 0; i < 40; i++) {
      await tester.drag(
        inResults(find.byType(CustomScrollView)),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
    }
    expect(
      searches().map((RequestOptions r) => '${r.queryParameters['page']}'),
      <String>['1', '2', '3'],
    );
    expect(find.text('Đã hiển thị tất cả'), findsOneWidget);
    expect(
      tester.getBottomLeft(find.text('Đã hiển thị tất cả')).dy,
      lessThan(tester.getTopLeft(find.text('Trang chủ').last).dy),
    );
  });

  testWidgets('a failed page waits for the retry button', (
    WidgetTester tester,
  ) async {
    bool fail = true;
    onSearch = (RequestOptions request) async {
      if (fail && '${request.queryParameters['page']}' == '2') {
        return jsonResponse(<String, dynamic>{
          'message': 'Lỗi máy chủ',
        }, statusCode: 500);
      }
      return _page(request);
    };
    await results(tester, const PropertyFilters());
    for (int i = 0; i < 20; i++) {
      await tester.drag(
        inResults(find.byType(CustomScrollView)),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
    }
    expect(searches(), hasLength(2));

    fail = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(searches().length, greaterThanOrEqualTo(3));
    expect(find.text('Thử lại'), findsNothing);
  });

  testWidgets('sort asks the server and the empty state can be reset', (
    WidgetTester tester,
  ) async {
    onSearch = (RequestOptions request) async {
      return _page(
        request,
        total: request.queryParameters.containsKey('bedrooms') ? 0 : 5,
      );
    };
    await results(tester, const PropertyFilters(bedrooms: 5));
    expect(find.text('Không có sản phẩm phù hợp'), findsOneWidget);
    await tester.tap(find.text('Đặt lại bộ lọc'));
    await tester.pumpAndSettle();
    expect(find.text('5 bất động sản'), findsOneWidget);

    await tester.tap(find.text('Mới cập nhật'));
    await tester.pumpAndSettle();
    expect(find.text('Phù hợp nhất'), findsNothing);
    await tester.tap(find.text(PropertySort.priceAsc.label));
    await tester.pumpAndSettle();
    expect(searches().last.queryParameters['sort'], 'priceAsc');
  });

  testWidgets('filter sheet returns the chosen filters only when applied', (
    WidgetTester tester,
  ) async {
    useSize(tester, const Size(393, 1600), 1);
    await results(
      tester,
      const PropertyFilters(
        transaction: TransactionType.sale,
        maxPrice: 1000000000,
        project: ProjectSummary(id: 'the-krista', name: 'The Krista'),
      ),
    );
    await tester.tap(find.byTooltip('Bộ lọc'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Đang đếm…'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Xem 30 kết quả'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'The Krista'));
    await tester.pumpAndSettle();
    expect(find.text('Tất cả dự án'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutlinedButton, 'The Krista'), findsOneWidget);

    await tester.tap(find.text('Cho thuê').last);
    await tester.pumpAndSettle();
    expect(find.text('Dưới 5 triệu'), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng bộ lọc'));
    await tester.pumpAndSettle();
    expect(searches(), hasLength(1));

    await tester.tap(find.byTooltip('Bộ lọc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cho thuê').last);
    await tester.tap(find.text('3+'));
    for (final String label in <String>[
      '2+ PT',
      'Đông Nam',
      'Sổ hồng',
      'Đầy đủ nội thất',
    ]) {
      await tester.ensureVisible(find.text(label).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem 30 kết quả'));
    await tester.pumpAndSettle();
    final Map<String, dynamic> query = searches().last.queryParameters;
    expect(query['transaction'], 'Rent');
    expect('${query['bedrooms']}', '3');
    expect('${query['bathrooms']}', '2');
    expect(query['directions'], 'SouthEast');
    expect(query['legal'], 'PinkBook');
    expect(query['furniture'], 'Full');
    expect(query.containsKey('maxPrice'), isFalse);
    expect(query['project'], 'the-krista');
  });

  testWidgets('typing suggests, and each group opens the right results', (
    WidgetTester tester,
  ) async {
    await harness.pump(tester);
    await open(tester, '/home/user/search');
    expect(find.text('DỰ ÁN NỔI BẬT'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'quan 7');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    final RequestOptions suggest = harness.adapter.requests.lastWhere(
      (RequestOptions request) => request.path == '/mobile/catalog/suggest',
    );
    expect(suggest.queryParameters['q'], 'quan 7');

    await tester.tap(find.text('25 tin'));
    await tester.pumpAndSettle();
    expect(searches().last.queryParameters['location'], 'Quận 7');
    expect(searches().last.queryParameters.containsKey('q'), isFalse);
    await tester.tap(inResults(find.byTooltip('Quay lại')));
    await tester.pumpAndSettle();
    expect(find.byType(SearchView), findsOneWidget);

    await tester.tap(find.text('Tìm "quan 7"'));
    await tester.pumpAndSettle();
    expect(searches().last.queryParameters['q'], 'quan 7');
    await tester.tap(inResults(find.byType(TextField)), warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    expect(find.text('Tìm "quan 7"'), findsOneWidget);
  });

  for (final (Size size, double scale) in <(Size, double)>[
    (const Size(320, 568), 1.3),
    (const Size(393, 852), 1),
  ]) {
    testWidgets('no overflow at ${size.width} x $scale', (
      WidgetTester tester,
    ) async {
      useSize(tester, size, scale);
      await results(tester, const PropertyFilters(q: 'căn hộ'));
      expect(find.byType(PropertyCard), findsWidgets);
      await tester.tap(find.byTooltip('Bộ lọc'));
      await tester.pumpAndSettle();
      await tester.drag(find.text('LOẠI HÌNH'), const Offset(0, -900));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Đóng bộ lọc'));
      await tester.pumpAndSettle();
      tester.widget<ToggleButtons>(find.byType(ToggleButtons)).onPressed!(1);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await open(tester, '/home/user/search', extra: 'quan 7');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(find.text('Tìm "quan 7"'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
