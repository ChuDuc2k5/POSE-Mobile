import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/property/models/property.dart';
import 'package:pose_mobile/features/property/models/property_detail.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';
import 'package:pose_mobile/features/property/views/property_detail_view.dart';
import 'package:pose_mobile/features/recent/controllers/recently_viewed_controller.dart';
import 'package:pose_mobile/features/recent/views/recent_view.dart';
import 'package:pose_mobile/features/saved/views/widgets/saved_property_card.dart';
import 'package:pose_mobile/features/shell/views/user_shell.dart';

import '../../support/app_harness.dart';

String homeId(int n) => '00000000-0000-4000-8000-${'$n'.padLeft(12, '0')}';

Map<String, dynamic> homeJson(int n, {num price = 3000000000}) =>
    <String, dynamic>{
      'item': <String, dynamic>{
        'id': homeId(n),
        'name': 'Căn số $n',
        'location': 'Quận 7',
        'property_type': 'Apartment',
        'transaction_type': 'Sale',
        'availability': 'Available',
        'price': price,
        'area': 70,
        'bedrooms': 2,
      },
      'media': <Map<String, dynamic>>[
        <String, dynamic>{'id': 'photo-2', 'sort_order': 2},
        <String, dynamic>{'id': 'photo-1', 'sort_order': 1},
      ],
    };

PropertyDetail home(int n) => PropertyDetail.fromJson(homeJson(n));

void main() {
  late MemorySecureStore store;
  late RecordingHttpClientAdapter adapter;
  String? user;

  setUp(() {
    store = MemorySecureStore();
    user = 'user-1';
    adapter = RecordingHttpClientAdapter((_) async => jsonResponse(<int>[]));
  });

  RecentlyViewedController open() {
    final RecentlyViewedController controller = RecentlyViewedController(
      PropertyService(
        ApiClient(Dio()..httpClientAdapter = adapter, const AppConfig()),
      ),
      store,
      userId: () => user,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  List<String> names(RecentlyViewedController controller) =>
      controller.items.map((Property item) => item.name).toList();

  test('keeps homes newest first, once each, after a restart', () async {
    final RecentlyViewedController controller = open();
    await controller.record(home(1));
    await controller.record(home(2));
    await controller.record(home(1));
    expect(names(controller), <String>['Căn số 1', 'Căn số 2']);

    final RecentlyViewedController next = open();
    await next.load();
    expect(names(next), <String>['Căn số 1', 'Căn số 2']);
    final Property first = next.items.first;
    expect(first.price, 3000000000);
    expect(first.propertyType, PropertyType.apartment);
    expect(first.transactionType, TransactionType.sale);
    expect(first.availability, Availability.available);
    expect(first.coverId, 'photo-1');
  });

  test('keeps at most twenty', () async {
    final RecentlyViewedController controller = open();
    for (int n = 1; n <= 23; n++) {
      await controller.record(home(n));
    }
    expect(controller.items, hasLength(RecentlyViewedController.limit));
    expect(controller.items.first.name, 'Căn số 23');
    expect(controller.items.last.name, 'Căn số 4');
  });

  test('each account has its own list', () async {
    final RecentlyViewedController controller = open();
    await controller.record(home(1));
    controller.signedOut();
    expect(controller.items, isEmpty);
    user = 'user-2';
    await controller.load();
    expect(controller.items, isEmpty);
    await controller.record(home(2));
    controller.signedOut();
    user = 'user-1';
    await controller.load();
    expect(names(controller), <String>['Căn số 1']);
    await controller.forget('user-1');
    expect(store.values.keys, <String>[RecentlyViewedController.key('user-2')]);
  });

  test(
    'an unreadable list starts empty and nobody signed in is fine',
    () async {
      store.values[RecentlyViewedController.key('user-1')] = 'broken';
      final RecentlyViewedController controller = open();
      await controller.load();
      expect(controller.items, isEmpty);
      controller.signedOut();
      user = null;
      await controller.record(home(1));
      await controller.refresh();
      expect(controller.items, isEmpty);
    },
  );

  test('refresh updates prices and drops homes no longer listed', () async {
    final RecentlyViewedController controller = open();
    for (int n = 1; n <= 6; n++) {
      await controller.record(home(n));
    }
    adapter.handler = (RequestOptions request) async {
      final int n = int.parse(request.path.split('-').last);
      if (n == 2) {
        return jsonResponse(<String, String>{}, statusCode: 404);
      }
      return n == 3
          ? jsonResponse(<String, String>{}, statusCode: 400)
          : jsonResponse(homeJson(n, price: n * 1000000000));
    };
    await controller.refresh();
    expect(names(controller), <String>[
      'Căn số 6',
      'Căn số 5',
      'Căn số 4',
      'Căn số 3',
      'Căn số 1',
    ]);
    expect(controller.items.first.price, 6000000000);
    expect(controller.items.last.price, 1000000000);
  });

  test(
    'refresh without a connection keeps the list and stops asking',
    () async {
      final RecentlyViewedController controller = open();
      for (int n = 1; n <= 9; n++) {
        await controller.record(home(n));
      }
      adapter.handler = (RequestOptions request) async =>
          throw DioException.connectionError(
            requestOptions: request,
            reason: 'offline',
          );
      await controller.refresh();
      expect(controller.items, hasLength(9));
      expect(
        adapter.requests.map((RequestOptions request) => request.path).toSet(),
        hasLength(4),
      );
    },
    timeout: const Timeout(Duration(minutes: 1)),
  );

  Future<AppHarness> openApp(WidgetTester tester) async {
    final AppHarness harness = AppHarness(
      handler: (RequestOptions request) async {
        const String prefix = '/mobile/catalog/properties/';
        if (request.path.startsWith(prefix)) {
          return jsonResponse(
            homeJson(int.parse(request.path.split('-').last)),
          );
        }
        if (request.path == '/mobile/catalog/home') {
          return jsonResponse(<String, dynamic>{'total': 0});
        }
        return jsonResponse(<String, dynamic>{'items': <dynamic>[]});
      },
    );
    await harness.storage.write(storedSession());
    addTearDown(harness.dispose);
    await harness.pump(tester);
    return harness;
  }

  testWidgets('an opened home shows on the home page and in the list', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = await openApp(tester);
    expect(find.text('Đã xem gần đây'), findsNothing);
    BuildContext context = tester.element(find.byType(UserShell));
    GoRouterHelper(context).push('/properties/${homeId(1)}');
    await tester.pumpAndSettle();
    expect(find.byType(PropertyDetailView), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Đã xem gần đây'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Căn số 1'), findsOneWidget);
    context = tester.element(find.byType(UserShell));
    GoRouterHelper(context).push('/recent');
    await tester.pumpAndSettle();
    expect(find.byType(RecentView), findsOneWidget);
    expect(find.byType(SavedPropertyCard), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Xoá khỏi đã xem Căn số 1'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa xem bất động sản nào'), findsOneWidget);
    await tester.tap(find.text('Hoàn tác'));
    await tester.pumpAndSettle();
    expect(find.byType(SavedPropertyCard), findsOneWidget);
    await tester.tap(find.text('Xoá hết'));
    await tester.pumpAndSettle();
    expect(find.byType(SavedPropertyCard), findsNothing);
    expect(harness.store.values[RecentlyViewedController.key('user-1')], '[]');
    expect(tester.takeException(), isNull);
  });
}
