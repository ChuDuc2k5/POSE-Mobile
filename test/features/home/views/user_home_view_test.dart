import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/app/app.dart';
import 'package:pose_mobile/features/property/models/property.dart';
import 'package:pose_mobile/features/property/models/property_filters.dart';
import 'package:pose_mobile/features/property/views/property_detail_view.dart';
import 'package:pose_mobile/features/property/views/widgets/property_image.dart';
import 'package:pose_mobile/features/search/views/results_view.dart';
import 'package:pose_mobile/features/search/views/search_view.dart';
import 'package:pose_mobile/features/home/views/widgets/home_chrome_widgets.dart';

import '../../../support/app_harness.dart';

Future<AppHarness> pumpHome(
  WidgetTester tester, {
  required Map<String, dynamic> feed,
  HarnessRequestHandler? handler,
  bool settle = true,
}) async {
  final AppHarness harness = AppHarness(
    initialSession: storedSession(),
    handler:
        handler ??
        (options) async {
          if (options.path == '/mobile/catalog/home') {
            return jsonResponse(feed);
          }
          if (options.path == '/customer/favorites/status') {
            return jsonResponse(<String, dynamic>{'ids': <String>[]});
          }
          return jsonResponse(<String, dynamic>{});
        },
  );
  addTearDown(harness.dispose);
  unawaited(harness.sessions.restore());
  await tester.pumpWidget(
    PropertyImageScope(
      builder: (BuildContext context, String? url, int cacheWidth) {
        return ColoredBox(
          color: Colors.grey,
          child: Center(child: Text(url == null ? 'no-image' : 'image')),
        );
      },
      child: TeravaApp(dependencies: harness.dependencies),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  await tester.pump(const Duration(milliseconds: 50));
  return harness;
}

Map<String, dynamic> emptyFeed() {
  return <String, dynamic>{
    'total': 0,
    'types': <dynamic>[],
    'projects': <dynamic>[],
    'latest': <dynamic>[],
    'rent': <dynamic>[],
  };
}

Map<String, dynamic> fullFeed() {
  final List<String> types = <String>[
    'Apartment',
    'House',
    'Land',
    'Villa',
    'Office',
    'Shop',
  ];
  return <String, dynamic>{
    'total': 532,
    'types': <dynamic>[
      for (int index = 0; index < types.length; index++)
        <String, dynamic>{
          'type': types[index],
          'total': 10 + index,
          'cover_id': 'type-cover-$index',
        },
    ],
    'projects': <dynamic>[
      <String, dynamic>{
        'id': 'project-1',
        'name': 'Khu đô thị ven sông với tên dự án rất dài để kiểm tra cắt chữ',
        'area': 'Thành phố Thủ Đức',
        'total': 14,
        'cover_id': 'project-cover-1',
      },
      <String, dynamic>{
        'id': 'project-2',
        'name': 'The Aurelia Residences',
        'area': 'Quận 1',
        'total': 8,
      },
      <String, dynamic>{
        'id': 'project-3',
        'name': 'Lumen Park',
        'area': 'Quận 7',
        'total': 3,
      },
    ],
    'latest': <dynamic>[
      for (int index = 0; index < 8; index++)
        _propertyJson('latest-$index', name: 'Căn hộ mới cập nhật $index'),
    ],
    'rent': <dynamic>[
      for (int index = 0; index < 8; index++)
        _propertyJson(
          'rent-$index',
          name: index == 7
              ? 'Căn cho thuê cuối cùng với tên rất dài để kiểm tra bố cục'
              : 'Nhà cho thuê $index',
          transaction: 'Rent',
          nullable: index == 7,
        ),
    ],
  };
}

Map<String, dynamic> _propertyJson(
  String id, {
  required String name,
  String transaction = 'Sale',
  bool nullable = false,
}) {
  return <String, dynamic>{
    'id': id,
    'code': 'CODE-$id',
    'name': name,
    'location': nullable ? '' : 'Quận Bình Thạnh',
    'description': '',
    'property_type': 'Apartment',
    'area': nullable ? null : 72,
    'bedrooms': nullable ? null : 2,
    'price': nullable ? null : 3200000000,
    'currency': 'VND',
    'availability': 'Available',
    'transaction_type': transaction,
    'price_period': transaction == 'Rent' ? 'Month' : 'Total',
    'project_id': 'project-1',
    'project_name': 'The Aurelia Residences',
    'subdivision_name': null,
    'amenities': '',
    'cover_id': nullable ? null : 'cover-$id',
    'updated_at': '2026-12-22T00:00:00Z',
  };
}

void main() {
  testWidgets(
    'uses one home request and shows real counts while hiding empty sections',
    (WidgetTester tester) async {
      final Map<String, dynamic> feed = <String, dynamic>{
        'total': 532,
        'types': <dynamic>[
          <String, dynamic>{'type': 'Apartment', 'total': 183},
          <String, dynamic>{'type': 'Villa', 'total': 14},
        ],
        'projects': <dynamic>[],
        'latest': <dynamic>[],
        'rent': <dynamic>[],
      };
      await pumpHome(tester, feed: feed);

      expect(find.text('532 tin'), findsOneWidget);
      expect(find.text('2 loại hình'), findsOneWidget);
      expect(find.text('183 tin'), findsOneWidget);
      expect(find.text('Dự án nổi bật'), findsNothing);
      expect(find.text('Bất động sản mới cập nhật'), findsNothing);
      expect(find.text('Đang cho thuê'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'static home content remains usable at 320 px and text scale 1.3',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpHome(tester, feed: emptyFeed());

      expect(
        find.text('Khám phá bất động sản cao cấp với TERAVA.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('type and assistant taps navigate to their destinations', (
    WidgetTester tester,
  ) async {
    await pumpHome(
      tester,
      feed: <String, dynamic>{
        'total': 1,
        'types': <dynamic>[
          <String, dynamic>{'type': 'Apartment', 'total': 1},
        ],
        'projects': <dynamic>[],
        'latest': <dynamic>[],
        'rent': <dynamic>[],
      },
    );

    final Finder type = find.text('Căn hộ').first;
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pump();
    await tester.tap(type);
    await tester.pumpAndSettle();
    expect(find.byType(ResultsView), findsOneWidget);
  });

  testWidgets('assistant example opens the assistant tab', (
    WidgetTester tester,
  ) async {
    await pumpHome(tester, feed: emptyFeed());

    final Finder chip = find.text('Căn hộ dưới 3 tỷ');
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pump();
    await tester.tap(chip);
    await _settleChat(tester);
    expect(find.text('Trợ lý AI'), findsWidgets);
  });

  testWidgets(
    'full feed requests once, keeps its cards across tabs, and batches favourites',
    (WidgetTester tester) async {
      final AppHarness harness = await pumpHome(tester, feed: fullFeed());

      expect(
        harness.adapter.requests
            .where(
              (RequestOptions request) =>
                  request.path == '/mobile/catalog/home',
            )
            .length,
        1,
      );
      expect(find.text('11 tin'), findsOneWidget);
      expect(find.text('Dự án nổi bật'), findsOneWidget);
      expect(find.text('Bất động sản mới cập nhật'), findsOneWidget);
      expect(find.text('Đang cho thuê'), findsOneWidget);
      expect(
        harness.adapter.requests
            .where(
              (RequestOptions request) =>
                  request.path == '/customer/favorites/status',
            )
            .length,
        1,
      );

      await tester.tap(find.text('Tài khoản'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Trang chủ'));
      await tester.pumpAndSettle();
      expect(
        harness.adapter.requests
            .where(
              (RequestOptions request) =>
                  request.path == '/mobile/catalog/home',
            )
            .length,
        1,
      );
    },
  );

  testWidgets('failed initial feed shows the server message and retry works', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = await pumpHome(
      tester,
      feed: emptyFeed(),
      handler: (RequestOptions options) async {
        if (options.path == '/mobile/catalog/home') {
          return jsonResponse(<String, String>{
            'message': 'Máy chủ tạm thời bận.',
          }, statusCode: 400);
        }
        return jsonResponse(<String, dynamic>{'ids': <String>[]});
      },
    );
    expect(find.text('TERAVA'), findsOneWidget);
    expect(find.text('Máy chủ tạm thời bận.'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);

    harness.adapter.handler = (RequestOptions options) async {
      if (options.path == '/mobile/catalog/home') {
        return jsonResponse(fullFeed());
      }
      return jsonResponse(<String, dynamic>{'ids': <String>[]});
    };
    await tester.ensureVisible(find.text('Thử lại'));
    await tester.pump();
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dự án nổi bật'));
    expect(find.text('Dự án nổi bật'), findsOneWidget);
  });

  testWidgets(
    'waking notice is transient and refresh failure keeps old cards',
    (WidgetTester tester) async {
      final Completer<ResponseBody> pending = Completer<ResponseBody>();
      final AppHarness harness = await pumpHome(
        tester,
        feed: emptyFeed(),
        settle: false,
        handler: (RequestOptions options) async {
          if (options.path == '/mobile/catalog/home') {
            return pending.future;
          }
          return jsonResponse(<String, dynamic>{'ids': <String>[]});
        },
      );
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Đang kết nối máy chủ…'), findsOneWidget);
      pending.complete(jsonResponse(fullFeed()));
      await tester.pumpAndSettle();
      expect(find.text('Đang kết nối máy chủ…'), findsNothing);
      expect(find.text('Dự án nổi bật'), findsOneWidget);

      harness.adapter.handler = (RequestOptions options) async {
        if (options.path == '/mobile/catalog/home') {
          return jsonResponse(<String, String>{
            'message': 'Không thể làm mới lúc này.',
          }, statusCode: 400);
        }
        return jsonResponse(<String, dynamic>{'ids': <String>[]});
      };
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 500),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('Dự án nổi bật'), findsOneWidget);
      expect(find.text('Không thể làm mới lúc này.'), findsOneWidget);
    },
  );

  testWidgets(
    'home cards and links carry their exact destinations and filters',
    (WidgetTester tester) async {
      await pumpHome(tester, feed: fullFeed());

      await tester.ensureVisible(find.text('Căn hộ').first);
      await tester.pump();
      await tester.tap(find.text('Căn hộ').first);
      await tester.pumpAndSettle();
      ResultsView results = tester.widget<ResultsView>(
        find.byType(ResultsView),
      );
      expect(results.filters.types, <PropertyType>{PropertyType.apartment});
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.text(
          'Khu đô thị ven sông với tên dự án rất dài để kiểm tra cắt chữ',
        ),
      );
      await tester.pump();
      await tester.tap(
        find.text(
          'Khu đô thị ven sông với tên dự án rất dài để kiểm tra cắt chữ',
        ),
      );
      await tester.pumpAndSettle();
      results = tester.widget<ResultsView>(find.byType(ResultsView));
      expect(results.filters.project?.id, 'project-1');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Xem tất cả').first);
      await tester.pump();
      await tester.tap(find.text('Xem tất cả').first);
      await tester.pumpAndSettle();
      results = tester.widget<ResultsView>(find.byType(ResultsView));
      expect(results.filters, const PropertyFilters());
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Đang cho thuê'));
      await tester.ensureVisible(find.text('Xem tất cả').last);
      await tester.pump();
      await tester.tap(find.text('Xem tất cả').last);
      await tester.pumpAndSettle();
      results = tester.widget<ResultsView>(find.byType(ResultsView));
      expect(results.filters.transaction, TransactionType.rent);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Căn hộ mới cập nhật 0'));
      await tester.pump();
      await tester.tap(find.text('Căn hộ mới cập nhật 0'));
      await tester.pumpAndSettle();
      expect(find.byType(PropertyDetailView), findsOneWidget);
      expect(
        tester.widget<PropertyDetailView>(find.byType(PropertyDetailView)).id,
        'latest-0',
      );
    },
  );

  testWidgets('hero, avatar, and filter controls are actionable', (
    WidgetTester tester,
  ) async {
    await pumpHome(tester, feed: emptyFeed());

    await tester.tap(find.text('Tìm bất động sản').first);
    await _settleChat(tester);
    expect(find.byType(SearchView), findsWidgets);
    await tester.tap(find.text('Trang chủ'));
    await _settleChat(tester);

    await tester.tap(find.text('Nhận tư vấn'));
    await _settleChat(tester);
    expect(find.text('Trợ lý AI'), findsWidgets);
    await tester.tap(find.text('Trang chủ'));
    await _settleChat(tester);

    await tester.tap(find.byTooltip('Tài khoản'));
    await _settleChat(tester);
    expect(find.text('Minh Anh'), findsOneWidget);
    await tester.tap(find.text('Trang chủ'));
    await _settleChat(tester);

    await tester.tap(find.byTooltip('Bộ lọc'));
    await _settleChat(tester);
    expect(find.text('Bộ lọc'), findsOneWidget);
  });

  testWidgets(
    'the measured search overlap accepts a tap above its bottom edge',
    (WidgetTester tester) async {
      await pumpHome(tester, feed: emptyFeed());
      final Rect bar = tester.getRect(find.byType(HomeSearchBar));
      await tester.tapAt(Offset(bar.left + 24, bar.bottom - 4));
      await tester.pumpAndSettle();
      expect(find.byType(SearchView), findsWidgets);
    },
  );

  testWidgets('long full feed has no overflow at both required sizes', (
    WidgetTester tester,
  ) async {
    for (final Size size in <Size>[
      const Size(320, 568),
      const Size(393, 852),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = size.width == 320
          ? 1.3
          : 1;
      await pumpHome(tester, feed: fullFeed());
      await tester.drag(find.byType(ListView).first, const Offset(0, -10000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Đăng ký tư vấn'), findsOneWidget);
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

Future<void> _settleChat(WidgetTester tester) async {
  for (int step = 0; step < 12; step++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
