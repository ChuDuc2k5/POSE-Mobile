import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/account/views/phone_verify_view.dart';
import 'package:pose_mobile/features/assistant/views/assistant_view.dart';
import 'package:pose_mobile/features/inquiry/controllers/inquiries_controller.dart';
import 'package:pose_mobile/features/inquiry/models/inquiry.dart';
import 'package:pose_mobile/features/inquiry/services/inquiry_service.dart';
import 'package:pose_mobile/features/inquiry/views/inquiries_view.dart';
import 'package:pose_mobile/features/inquiry/views/inquiry_detail_view.dart';
import 'package:pose_mobile/features/notifications/models/notification_target.dart';
import 'package:pose_mobile/features/notifications/views/notification_navigation.dart';
import 'package:pose_mobile/features/shell/views/user_shell.dart';

import '../../support/app_harness.dart';

const String firstId = '11111111-1111-4111-8111-111111111111';
const String otherId = '22222222-2222-4222-8222-222222222222';

Map<String, dynamic> row(
  String id, {
  String status = 'Received',
  String? property = 'Căn hộ Quận 7',
}) => <String, dynamic>{
  'id': id,
  'property_id': null,
  'property_name': property,
  'name': 'Minh Anh',
  'phone': '+84909123456',
  'email': 'minh@example.com',
  'channel': 'Email',
  'preferred_time': '',
  'message': 'Cần căn gần trường học',
  'status': status,
  // 00:30 the next day in Vietnam.
  'created_at': '2026-12-20T17:30:00Z',
};

Future<AppHarness> openApp(
  WidgetTester tester,
  List<Map<String, dynamic>> rows, {
  Future<ResponseBody?> Function(RequestOptions request)? handler,
}) async {
  final AppHarness harness = AppHarness(
    handler: (request) async {
      final ResponseBody? custom = await handler?.call(request);
      if (custom != null) return custom;
      if (request.path == '/customer/inquiries') {
        final int page = int.parse(request.queryParameters['page'] as String);
        final int size = int.parse(
          request.queryParameters['pageSize'] as String,
        );
        return jsonResponse(<String, dynamic>{
          'items': rows.skip((page - 1) * size).take(size).toList(),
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
  return harness;
}

Future<void> openList(WidgetTester tester) async {
  await tester.tap(find.text('Tài khoản'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Yêu cầu tư vấn'));
  await tester.tap(find.text('Yêu cầu tư vấn'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('list shows the Vietnam date, status and opens the detail', (
    tester,
  ) async {
    await openApp(tester, <Map<String, dynamic>>[
      row(firstId),
      row(otherId, status: 'NeedsReview', property: null),
    ]);
    await openList(tester);
    expect(find.byType(InquiriesView), findsOneWidget);
    expect(find.text('Đã tiếp nhận'), findsOneWidget);
    expect(find.text('Chờ kiểm tra'), findsOneWidget);
    expect(find.text('Tư vấn theo nhu cầu'), findsOneWidget);
    expect(find.text('Gửi 21/12/2026 · Mã 11111111'), findsOneWidget);
    await tester.tap(find.text('Căn hộ Quận 7'));
    await tester.pumpAndSettle();
    expect(find.byType(InquiryDetailView), findsOneWidget);
    expect(find.text('YÊU CẦU #11111111'), findsOneWidget);
    expect(find.textContaining('00:30 · 21/12/2026'), findsOneWidget);
    expect(find.text('Chuyên viên liên hệ'), findsOneWidget);
    expect(find.text('+84 909 123 456'), findsOneWidget);
    expect(find.text('Nhắn chuyên viên'), findsOneWidget);
  });

  testWidgets('a request waiting for the phone leads to verification', (
    tester,
  ) async {
    await openApp(tester, <Map<String, dynamic>>[
      row(firstId, status: 'PendingVerification'),
    ]);
    await openList(tester);
    await tester.tap(find.text('Căn hộ Quận 7'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xác minh số điện thoại'));
    await tester.pumpAndSettle();
    expect(find.byType(PhoneVerifyView), findsOneWidget);
  });

  testWidgets('notification opens the request, or the list when unknown', (
    tester,
  ) async {
    await openApp(tester, <Map<String, dynamic>>[row(firstId)]);
    final GoRouter router = GoRouter.of(tester.element(find.byType(UserShell)));
    openNotificationTarget(
      router,
      const NotificationTarget(screen: 'inquiry', id: firstId),
    );
    await tester.pumpAndSettle();
    expect(find.text('Căn hộ Quận 7'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    openNotificationTarget(
      router,
      const NotificationTarget(screen: 'inquiry', id: otherId),
    );
    await tester.pumpAndSettle();
    expect(find.text('Không tìm thấy yêu cầu này'), findsOneWidget);
    await tester.tap(find.text('Xem tất cả yêu cầu'));
    await tester.pumpAndSettle();
    expect(find.byType(InquiriesView), findsOneWidget);
  });

  testWidgets('new request leads to the assistant', (tester) async {
    await openApp(tester, <Map<String, dynamic>>[]);
    await openList(tester);
    expect(find.text('Chưa có yêu cầu tư vấn'), findsOneWidget);
    await tester.tap(find.text('Gửi yêu cầu đầu tiên'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trao đổi với Trợ lý AI'));
    // The assistant's welcome animation never settles.
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(AssistantView), findsOneWidget);
    expect(find.byType(InquiriesView), findsNothing);
  });

  testWidgets('new request can message an advisor directly', (tester) async {
    final AppHarness harness = await openApp(
      tester,
      <Map<String, dynamic>>[],
      handler: (request) async =>
          request.path == '/conversations' && request.method == 'POST'
          ? jsonResponse(<String, String>{
              'code': 'NO_SALES',
              'message': 'x',
            }, statusCode: 409)
          : null,
    );
    await openList(tester);
    await tester.tap(find.text('Gửi yêu cầu đầu tiên'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nhắn chuyên viên'));
    await tester.pumpAndSettle();
    expect(find.textContaining('chưa có chuyên viên phù hợp'), findsOneWidget);
    expect(
      harness.adapter.requests.where(
        (r) => r.path == '/conversations' && r.method == 'POST',
      ),
      hasLength(1),
    );
  });

  testWidgets('scrolling loads the next page; large text fits', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openApp(tester, <Map<String, dynamic>>[
      for (int i = 0; i < 25; i++) row('request-$i', property: 'Căn số $i'),
    ]);
    await openList(tester);
    await tester.scrollUntilVisible(
      find.text('Căn số 24'),
      600,
      scrollable: find
          .descendant(
            of: find.byType(InquiriesView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Căn số 24'));
    await tester.pumpAndSettle();
    expect(find.byType(InquiryDetailView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('controller retries a failed next page', (tester) async {
    bool fail = false;
    final AppHarness harness = await openApp(
      tester,
      <Map<String, dynamic>>[for (int i = 0; i < 25; i++) row('request-$i')],
      handler: (request) async => fail && request.path == '/customer/inquiries'
          ? jsonResponse(<String, String>{
              'message': 'Không có quyền.',
            }, statusCode: 403)
          : null,
    );
    final InquiriesController controller = InquiriesController(
      InquiryService(harness.dependencies.api),
    );
    addTearDown(controller.dispose);
    await tester.runAsync(controller.load);
    expect(controller.items, hasLength(20));
    fail = true;
    await tester.runAsync(controller.loadMore);
    expect(controller.loadMoreError, 'Không có quyền.');
    expect(controller.items, hasLength(20));
    fail = false;
    await tester.runAsync(controller.loadMore);
    expect(controller.items, hasLength(25));
    expect(controller.hasMore, isFalse);
  });

  test('rows without an id or date are skipped', () {
    expect(Inquiry.fromJson(<String, dynamic>{'id': 'x'}), isNull);
    expect(
      Inquiry.fromJson(row(firstId, status: 'Other'))!.status,
      InquiryStatus.unknown,
    );
  });
}
