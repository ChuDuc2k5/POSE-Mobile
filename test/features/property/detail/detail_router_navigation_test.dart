import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/app/router.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';
import 'package:pose_mobile/features/messages/services/messages_realtime.dart';
import 'package:pose_mobile/features/notifications/controllers/notifications_controller.dart';
import 'package:pose_mobile/features/property/controllers/favorites_controller.dart';
import 'package:pose_mobile/features/search/views/results_view.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../support/app_harness.dart';
import '../../../support/property_image_test_support.dart';

const String routerPropertyId = '44444444-4444-4444-8444-444444444444';

void main() {
  testWidgets(
    'root detail pushes project results without duplicating the shell',
    (WidgetTester tester) async {
      final AppHarness harness = AppHarness(
        initialSession: storedSession(),
        handler: (options) async {
          if (options.path == '/mobile/catalog/properties/$routerPropertyId') {
            return jsonResponse(<String, dynamic>{
              'item': <String, dynamic>{
                'id': routerPropertyId,
                'name': 'Căn hộ Aurora',
                'location': 'Quận 7',
                'property_type': 'Apartment',
                'price': 1000000000,
                'currency': 'VND',
                'availability': 'Available',
                'transaction_type': 'Sale',
                'price_period': 'Total',
              },
              'details': <String, dynamic>{},
              'project': <String, dynamic>{
                'id': 'aurora',
                'name': 'The Aurora',
              },
              'amenities': <dynamic>[],
              'media': <dynamic>[],
              'documents': <dynamic>[],
            });
          }
          if (options.path == '/properties/$routerPropertyId/similar') {
            return jsonResponse(<String, dynamic>{'items': <dynamic>[]});
          }
          if (options.path == '/catalog/properties/$routerPropertyId/view' ||
              options.path == '/customer/favorites/status') {
            return jsonResponse(<String, dynamic>{'ids': <String>[]});
          }
          return jsonResponse(<String, dynamic>{});
        },
      );
      addTearDown(harness.dispose);
      await harness.sessions.restore();
      final GoRouter router = createRouter(harness.dependencies);

      await tester.pumpWidget(
        testPropertyImageScope(
          child: MultiProvider(
            providers: <SingleChildWidget>[
              ChangeNotifierProvider<SessionController>.value(
                value: harness.sessions,
              ),
              Provider<MessagesRealtimeOwner>.value(
                value: harness.dependencies.messagesOwner,
              ),
              ChangeNotifierProvider<NotificationsController>.value(
                value: harness.dependencies.notifications,
              ),
              ChangeNotifierProvider<FavoritesController>.value(
                value: harness.dependencies.favorites,
              ),
              Provider<PropertyService>.value(
                value: harness.dependencies.properties,
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        ),
      );
      router.go('/home/user/results');
      await tester.pumpAndSettle();
      expect(find.byType(ResultsView), findsOneWidget);

      router.push('/properties/$routerPropertyId');
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('The Aurora'));
      await tester.pumpAndSettle();
      expect(find.byType(ResultsView), findsOneWidget);
      expect(tester.takeException(), isNull);

      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Căn hộ Aurora'), findsAtLeastNWidgets(1));
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(ResultsView), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
