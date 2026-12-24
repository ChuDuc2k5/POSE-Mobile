import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/widgets/primary_button.dart';
import 'package:pose_mobile/features/property/models/property_detail.dart';
import 'package:pose_mobile/features/saved/models/compare_rows.dart';
import 'package:pose_mobile/features/saved/views/compare_view.dart';

import '../../support/app_harness.dart';
import 'saved_controller_test.dart' show savedRow;
import 'saved_view_test.dart' show openSaved;

Map<String, dynamic> homeJson(
  String id, {
  num? price = 3000000000,
  num area = 60,
  String transaction = 'Sale',
  Map<String, dynamic> details = const <String, dynamic>{},
}) => <String, dynamic>{
  'item': <String, dynamic>{
    'id': id,
    'name': 'Căn $id',
    'location': 'Quận 7',
    'property_type': 'Apartment',
    'transaction_type': transaction,
    'price_period': transaction == 'Rent' ? 'Month' : 'Total',
    'availability': 'Available',
    'currency': 'VND',
    'price': price,
    'area': area,
    'bedrooms': 2,
  },
  'details': details,
};

CompareRow? row(List<Map<String, dynamic>> homes, String label) =>
    compareRows(homes.map(PropertyDetail.fromJson).toList())
        .where((row) => row.label == label)
        .firstOrNull;

void main() {
  test('marks the lowest price and the largest area', () {
    final List<Map<String, dynamic>> homes = <Map<String, dynamic>>[
      homeJson('a', price: 4000000000, area: 80),
      homeJson('b', price: 3000000000, area: 50),
    ];
    expect(row(homes, 'Giá')!.best, <int>{1});
    expect(row(homes, 'Giá mỗi m²')!.best, <int>{0});
    expect(row(homes, 'Diện tích')!.best, <int>{0});
    expect(row(homes, 'Phòng ngủ')!.best, isEmpty, reason: 'both are equal');
  });

  test('never ranks figures that cannot be compared', () {
    expect(
      row(<Map<String, dynamic>>[
        homeJson('a'),
        homeJson('b', price: 20000000, transaction: 'Rent'),
      ], 'Giá')!.best,
      isEmpty,
    );
    expect(
      row(<Map<String, dynamic>>[
        homeJson('a'),
        homeJson('b', price: null),
      ], 'Giá')!.best,
      isEmpty,
    );
  });

  test('hides lines nobody has and keeps the ones somebody has', () {
    final List<Map<String, dynamic>> homes = <Map<String, dynamic>>[
      homeJson('a', details: <String, dynamic>{'legal': 'Sổ hồng'}),
      homeJson('b'),
    ];
    expect(row(homes, 'Pháp lý')!.values, <String?>['Sổ hồng', null]);
    expect(row(homes, 'Hướng'), isNull);
  });

  group('screen', () {
    Future<AppHarness> choose(
      WidgetTester tester, {
      FutureOr<ResponseBody> Function(String id)? detail,
    }) async {
      final AppHarness harness = await openSaved(
        tester,
        <Map<String, dynamic>>[
          for (final String id in <String>['a', 'b', 'c', 'd']) savedRow(id),
          savedRow('gone', listed: false),
        ],
        handler: (RequestOptions request) async {
          const String path = '/mobile/catalog/properties/';
          if (!request.path.startsWith(path) ||
              request.path.endsWith('/similar')) {
            return null;
          }
          final String id = request.path.substring(path.length);
          return await detail?.call(id) ??
              jsonResponse(homeJson(id, area: id == 'a' ? 90 : 60));
        },
      );
      await tester.tap(find.text('So sánh'));
      await tester.pumpAndSettle();
      return harness;
    }

    Future<void> pick(WidgetTester tester, String id) async {
      await tester.scrollUntilVisible(
        find.text('Căn $id'),
        120,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Căn $id'));
      await tester.pumpAndSettle();
    }

    PrimaryButton button(WidgetTester tester) =>
        tester.widget(find.byType(PrimaryButton));

    testWidgets('two chosen homes open side by side', (tester) async {
      await choose(tester);
      expect(button(tester).onPressed, isNull);
      expect(find.text('Đặt lịch xem'), findsNothing);
      await pick(tester, 'a');
      expect(button(tester).onPressed, isNull);
      await pick(tester, 'b');
      await tester.tap(find.text('So sánh 2 căn'));
      await tester.pumpAndSettle();
      expect(find.byType(CompareView), findsOneWidget);
      expect(find.text('90 m²'), findsOneWidget);
      expect(find.text('Rộng nhất'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Bỏ Căn a khỏi so sánh'));
      await tester.pumpAndSettle();
      expect(find.text('Cần ít nhất 2 căn để so sánh'), findsOneWidget);
      await tester.tap(find.text('Chọn căn khác'));
      await tester.pumpAndSettle();
      expect(find.text('So sánh 2 căn'), findsOneWidget);
    });

    testWidgets('a fourth home is refused with a reason', (tester) async {
      await choose(tester);
      for (final String id in <String>['a', 'b', 'c', 'd']) {
        await pick(tester, id);
      }
      expect(find.text('So sánh tối đa 3 căn mỗi lần.'), findsOneWidget);
      expect(find.text('So sánh 3 căn'), findsOneWidget);
    });

    testWidgets('a removed listing is left out and errors can be retried', (
      tester,
    ) async {
      bool broken = true;
      await choose(
        tester,
        detail: (id) {
          if (broken) {
            return jsonResponse(<String, String>{
              'message': 'Máy chủ lỗi.',
            }, statusCode: 400);
          }
          return id == 'c'
              ? jsonResponse(<String, String>{
                  'message': 'Không tìm thấy.',
                }, statusCode: 404)
              : jsonResponse(homeJson(id));
        },
      );
      for (final String id in <String>['a', 'b', 'c']) {
        await pick(tester, id);
      }
      await tester.tap(find.text('So sánh 3 căn'));
      await tester.pumpAndSettle();
      expect(find.text('Máy chủ lỗi.'), findsOneWidget);
      broken = false;
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      expect(find.textContaining('không còn hiển thị nên'), findsOneWidget);
      expect(find.text('Diện tích'), findsOneWidget);
    });

    testWidgets('three columns fit a narrow phone with large text', (
      tester,
    ) async {
      await choose(tester);
      for (final String id in <String>['a', 'b', 'c']) {
        await pick(tester, id);
      }
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      expect(find.byType(CompareView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
