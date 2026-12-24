import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/widgets/primary_button.dart';
import 'package:pose_mobile/features/property/views/report_sheet.dart';
import 'package:pose_mobile/features/shell/views/user_shell.dart';

import '../../../support/app_harness.dart';

const String _id = '22222222-2222-4222-8222-222222222222';

void main() {
  late AppHarness harness;
  int status = 200;

  Iterable<RequestOptions> reports() => harness.adapter.requests.where(
    (request) => request.path == '/customer/properties/$_id/report',
  );

  Future<void> open(WidgetTester tester) async {
    status = 200;
    harness = AppHarness(
      handler: (request) async {
        if (request.path == '/mobile/catalog/properties/$_id') {
          return jsonResponse(<String, dynamic>{
            'item': <String, dynamic>{
              'id': _id,
              'name': 'Căn Aurora',
              'location': 'Quận 7',
              'property_type': 'Apartment',
              'transaction_type': 'Sale',
              'availability': 'Available',
            },
          });
        }
        if (request.path.endsWith('/report') && status != 200) {
          return jsonResponse(<String, String>{
            'code': 'RATE_LIMIT',
            'message': 'Bạn đã báo nhiều tin hôm nay.',
          }, statusCode: status);
        }
        return jsonResponse(<String, dynamic>{});
      },
    );
    await harness.storage.write(storedSession());
    addTearDown(harness.dispose);
    await harness.pump(tester);
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(UserShell)))
        .push('/properties/$_id');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Báo tin sai hoặc đã bán'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Báo tin sai hoặc đã bán'));
    await tester.pumpAndSettle();
    expect(find.byType(ReportSheet), findsOneWidget);
  }

  PrimaryButton button(WidgetTester tester) => tester.widget(
    find.descendant(
      of: find.byType(ReportSheet),
      matching: find.byType(PrimaryButton),
    ),
  );

  testWidgets('sends the reason and thanks the customer', (tester) async {
    await open(tester);
    expect(button(tester).onPressed, isNull);
    await tester.tap(find.text('Đã bán hoặc đã cho thuê'));
    await tester.pump();
    await tester.tap(find.text('Gửi báo tin'));
    await tester.pumpAndSettle();
    expect(reports().single.method, 'POST');
    expect(reports().single.data, <String, dynamic>{
      'reason': 'Sold',
      'note': '',
    });
    expect(find.byType(ReportSheet), findsNothing);
    expect(
      find.text('Cảm ơn bạn. TERAVA sẽ kiểm tra lại tin này.'),
      findsOneWidget,
    );
  });

  testWidgets('"other" needs words, and a refusal keeps them', (tester) async {
    await open(tester);
    await tester.tap(find.text('Lý do khác'));
    await tester.pump();
    expect(button(tester).onPressed, isNull);
    await tester.enterText(find.byType(TextField).last, 'Sai địa chỉ');
    await tester.pumpAndSettle();
    status = 429;
    await tester.tap(find.text('Gửi báo tin'));
    await tester.pumpAndSettle();
    expect(find.text('Bạn đã báo nhiều tin hôm nay.'), findsOneWidget);
    expect(find.text('Sai địa chỉ'), findsOneWidget);
    expect(button(tester).onPressed, isNotNull);
  });
}
