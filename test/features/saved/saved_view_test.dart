import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/appointment/views/booking_sheet.dart';
import 'package:pose_mobile/features/auth/models/role.dart';
import 'package:pose_mobile/features/property/views/property_detail_view.dart';
import 'package:pose_mobile/features/saved/views/saved_view.dart';
import 'package:pose_mobile/features/saved/views/widgets/saved_property_card.dart';
import 'package:pose_mobile/features/shell/views/user_shell.dart';

import '../../support/app_harness.dart';
import 'saved_controller_test.dart' show savedRow;

Future<AppHarness> openSaved(
  WidgetTester tester,
  List<Map<String, dynamic>> rows, {
  Future<ResponseBody?> Function(RequestOptions request)? handler,
}) async {
  final AppHarness harness = AppHarness(
    handler: (request) async {
      final ResponseBody? custom = await handler?.call(request);
      if (custom != null) return custom;
      if (request.path == '/customer/favorites') {
        return jsonResponse(<String, dynamic>{
          'items': rows,
          'total': rows.length,
        });
      }
      return jsonResponse(<String, dynamic>{});
    },
  );
  await harness.storage.write(storedSession());
  addTearDown(harness.dispose);
  await harness.pump(tester);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Tài khoản'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Bất động sản đã lưu'));
  await tester.tap(find.text('Bất động sản đã lưu'));
  await tester.pumpAndSettle();
  return harness;
}

void main() {
  testWidgets('account opens the saved homes with count and price', (
    tester,
  ) async {
    await openSaved(tester, <Map<String, dynamic>>[
      savedRow('a', price: 4250000000),
      savedRow('b', type: 'Villa'),
    ]);
    expect(find.byType(SavedView), findsOneWidget);
    expect(find.text('2 mục'), findsOneWidget);
    expect(find.text('Căn a'), findsOneWidget);
    expect(find.text('4,25 tỷ'), findsOneWidget);
    await tester.tap(find.text('Biệt thự'));
    await tester.pumpAndSettle();
    expect(find.text('Căn a'), findsNothing);
    expect(find.text('Căn b'), findsOneWidget);
  });

  testWidgets('removing hides the card and undo saves it again', (
    tester,
  ) async {
    final AppHarness harness = await openSaved(tester, <Map<String, dynamic>>[
      savedRow('a'),
      savedRow('b'),
    ]);
    await tester.tap(find.bySemanticsLabel('Bỏ lưu Căn a'));
    await tester.pumpAndSettle();
    expect(find.text('Căn a'), findsNothing);
    expect(find.text('1 mục'), findsOneWidget);
    await tester.tap(find.text('Hoàn tác'));
    await tester.pumpAndSettle();
    expect(find.text('Căn a'), findsOneWidget);
    expect(
      harness.adapter.requests
          .where((request) => request.path == '/customer/favorites/a')
          .map((request) => request.method),
      <String>['DELETE', 'PUT'],
    );
  });

  testWidgets('a removed listing can only be unsaved', (tester) async {
    await openSaved(tester, <Map<String, dynamic>>[
      savedRow('gone', listed: false),
    ]);
    expect(find.text('Tin không còn hiển thị'), findsOneWidget);
    expect(find.text('Đặt lịch xem'), findsNothing);
    await tester.tap(find.text('Tin không còn hiển thị'));
    await tester.pumpAndSettle();
    expect(find.byType(SavedView), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Bỏ lưu tin không còn hiển thị'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có bất động sản nào được lưu'), findsOneWidget);
  });

  testWidgets('card opens the home and its link opens booking', (tester) async {
    await openSaved(tester, <Map<String, dynamic>>[savedRow('a')]);
    await tester.tap(find.text('Đặt lịch xem'));
    await tester.pumpAndSettle();
    expect(find.byType(BookingSheet), findsOneWidget);
    expect(find.byType(PropertyDetailView), findsNothing);
    Navigator.of(tester.element(find.byType(BookingSheet))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Căn a'));
    await tester.pumpAndSettle();
    expect(find.byType(PropertyDetailView), findsOneWidget);
  });

  testWidgets('error offers a retry, then the empty state', (tester) async {
    bool fail = true;
    await openSaved(
      tester,
      <Map<String, dynamic>>[],
      handler: (request) async => fail && request.path == '/customer/favorites'
          ? jsonResponse(<String, String>{
              'message': 'Không có quyền.',
            }, statusCode: 403)
          : null,
    );
    expect(find.text('Không có quyền.'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có bất động sản nào được lưu'), findsOneWidget);
  });

  testWidgets('narrow screen with large text does not overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openSaved(tester, <Map<String, dynamic>>[
      savedRow('a', price: 4250000000),
      savedRow('gone', listed: false),
    ]);
    expect(find.byType(SavedPropertyCard), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sales accounts are kept out', (tester) async {
    final AppHarness harness = AppHarness(
      handler: (_) async => jsonResponse(<String, dynamic>{}),
    );
    await harness.storage.write(storedSession(role: UserRole.sales));
    addTearDown(harness.dispose);
    await harness.pump(tester);
    await tester.pumpAndSettle();
    expect(find.byType(UserShell), findsNothing);
    final GoRouter router = GoRouter.of(
      tester.element(find.byType(Scaffold).first),
    );
    for (final String path in <String>[
      '/saved',
      '/inquiries',
      '/inquiries/x',
    ]) {
      router.go(path);
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/home/sales');
    }
  });
}
