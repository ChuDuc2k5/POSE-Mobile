import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/property/models/property_filters.dart';
import 'package:pose_mobile/features/property/views/gallery_view.dart';
import 'package:pose_mobile/features/property/views/property_detail_view.dart';
import 'package:pose_mobile/features/search/views/results_view.dart';
import 'package:pose_mobile/features/search/views/search_view.dart';
import 'package:pose_mobile/features/shell/views/widgets/bottom_nav.dart';

import '../../../support/app_harness.dart';

const String _id = '11111111-1111-4111-8111-111111111111';
const String _missing = '22222222-2222-4222-8222-222222222222';

Map<String, dynamic> _item({String availability = 'Available'}) {
  return <String, dynamic>{
    'id': _id,
    'code': 'TRV-1',
    'name': 'Căn hộ Aurora',
    'location': 'Quận 7',
    'property_type': 'Apartment',
    'transaction_type': 'Sale',
    'price': 4850000000,
    'currency': 'VND',
    'area': 73,
    'bedrooms': 2,
    'availability': availability,
  };
}

void main() {
  late AppHarness harness;
  String availability = 'Available';
  bool failDetail = false;

  setUp(() {
    availability = 'Available';
    failDetail = false;
    harness = AppHarness(
      initialSession: storedSession(),
      handler: (RequestOptions request) async {
        if (request.path == '/mobile/catalog/properties/$_missing') {
          return jsonResponse(<String, dynamic>{
            'message': 'Không tìm thấy.',
          }, statusCode: 404);
        }
        if (request.path == '/mobile/catalog/properties/$_id') {
          if (failDetail) {
            return jsonResponse(<String, dynamic>{
              'message': 'Máy chủ tạm thời bận.',
            }, statusCode: 500);
          }
          return jsonResponse(<String, dynamic>{
            'item': _item(availability: availability),
            'details': <String, dynamic>{'bathrooms': 2},
            'project': <String, dynamic>{'id': 'aurora', 'name': 'The Aurora'},
            'amenities': <dynamic>[],
            'media': <dynamic>[
              for (int i = 0; i < 4; i++)
                <String, dynamic>{'id': 'image-$i', 'kind': 'Image'},
            ],
            'documents': <dynamic>[],
          });
        }
        if (request.path == '/mobile/catalog/search') {
          return jsonResponse(<String, dynamic>{
            'items': <dynamic>[_item()],
            'total': 1,
            'page': 1,
            'pageSize': 12,
          });
        }
        return jsonResponse(<String, dynamic>{
          'total': 0,
          'types': <dynamic>[],
          'projects': <dynamic>[],
          'latest': <dynamic>[],
          'rent': <dynamic>[],
          'items': <dynamic>[],
          'ids': <dynamic>[],
        });
      },
    );
  });

  tearDown(() => harness.dispose());

  Future<void> open(WidgetTester tester, String path, {Object? extra}) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await harness.pump(tester);
    final BuildContext context = tester.element(find.text('Trang chủ').last);
    GoRouter.of(context).push(path, extra: extra);
    await tester.pumpAndSettle();
  }

  int requests(String path) {
    return harness.adapter.requests
        .where((RequestOptions request) => request.path == path)
        .length;
  }

  testWidgets(
    'results, listing, project results and back, one step at a time',
    (WidgetTester tester) async {
      await open(tester, '/home/user/results', extra: const PropertyFilters());
      expect(find.byType(BottomNav), findsOneWidget);
      await tester.tap(find.text('Căn hộ Aurora'));
      await tester.pumpAndSettle();
      expect(find.byType(PropertyDetailView), findsOneWidget);
      expect(find.byType(BottomNav), findsNothing);
      expect(requests('/catalog/properties/$_id/view'), 1);

      await tester.scrollUntilVisible(
        find.text('The Aurora'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('The Aurora'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(ResultsView), findsOneWidget);
      expect(
        harness.adapter.requests
            .lastWhere(
              (RequestOptions request) =>
                  request.path == '/mobile/catalog/search',
            )
            .queryParameters['project'],
        'aurora',
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(PropertyDetailView), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ResultsView), findsOneWidget);
      expect(find.byType(BottomNav), findsOneWidget);
    },
  );

  testWidgets('system back from the gallery keeps the viewed photo', (
    WidgetTester tester,
  ) async {
    await open(tester, '/properties/$_id');
    expect(find.text('1/4'), findsOneWidget);
    await tester.tapAt(const Offset(200, 180));
    await tester.pumpAndSettle();
    expect(find.byType(GalleryView), findsOneWidget);
    await tester.fling(
      find.descendant(
        of: find.byType(GalleryView),
        matching: find.byType(PageView),
      ),
      const Offset(-250, 0),
      800,
    );
    await tester.pumpAndSettle();
    expect(find.text('2/4'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(GalleryView), findsNothing);
    expect(find.text('2/4'), findsOneWidget);
    expect(tester.widget<PageView>(find.byType(PageView)).controller!.page, 1);
  });

  testWidgets('a removed listing leads to search and an error can be retried', (
    WidgetTester tester,
  ) async {
    await open(tester, '/properties/$_missing');
    expect(find.text('Bất động sản không còn hiển thị'), findsOneWidget);
    await tester.tap(find.text('Tìm bất động sản khác'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchView), findsOneWidget);
    expect(tester.takeException(), isNull);

    failDetail = true;
    GoRouter.of(tester.element(find.byType(SearchView)))
        .push('/properties/$_id');
    await tester.pumpAndSettle();
    expect(find.text('Máy chủ tạm thời bận.'), findsOneWidget);
    failDetail = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Đặt lịch xem'), findsOneWidget);
  });

  testWidgets('a reserved listing cannot be booked', (
    WidgetTester tester,
  ) async {
    availability = 'Reserved';
    await open(tester, '/properties/$_id');
    expect(find.text('Đặt lịch xem'), findsNothing);
    expect(find.text('Đã giữ chỗ'), findsWidgets);
  });

  for (final (String label, String destination) in <(String, String)>[
    ('Mở trợ lý AI', 'Trợ lý AI'),
    ('Mở tin nhắn', 'Tin nhắn'),
  ]) {
    testWidgets('$label opens its tab', (WidgetTester tester) async {
      await open(tester, '/properties/$_id');
      await tester.tap(find.bySemanticsLabel(label).first);
      await _settleChat(tester);
      expect(find.byType(PropertyDetailView), findsNothing);
      expect(find.byType(BottomNav), findsOneWidget);
      expect(find.text(destination), findsWidgets);
    });
  }
}

Future<void> _settleChat(WidgetTester tester) async {
  for (int step = 0; step < 12; step++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
