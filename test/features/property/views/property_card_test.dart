import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/property/controllers/favorites_controller.dart';
import 'package:pose_mobile/features/property/models/property.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';
import 'package:pose_mobile/features/property/views/widgets/property_card.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../support/test_doubles.dart';

Property property() => Property.fromJson(<String, dynamic>{
  'id': '1',
  'name': 'Căn hộ trung tâm',
  'location': 'Quận 1',
  'property_type': 'Apartment',
  'area': 46.7,
  'bedrooms': 2,
  'bathrooms': 2,
  'direction': 'Đông',
  'price': 1000000000,
  'currency': 'VND',
  'transaction_type': 'Sale',
  'price_period': 'Total',
});

void main() {
  testWidgets(
    'list is vertical, full width, labelled, and bookmark does not open card',
    (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      int opened = 0;
      final PropertyService service = PropertyService(
        ApiClient(
          Dio()
            ..httpClientAdapter = FakeHttpAdapter(
              (_) async => jsonResponse(<String, dynamic>{'ids': <String>[]}),
            ),
          const AppConfig(),
        ),
      );
      final FavoritesController favorites = FavoritesController(service);
      addTearDown(favorites.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: <SingleChildWidget>[
            Provider<PropertyService>.value(value: service),
            ChangeNotifierProvider<FavoritesController>.value(value: favorites),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ListView(
                children: <Widget>[
                  PropertyCard.list(
                    property: property(),
                    onTap: () => opened++,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text('1 tỷ'), findsOneWidget);
      expect(find.text('2 PT'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Căn hộ trung tâm')), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(RegExp('Lưu bất động sản')));
      await tester.pumpAndSettle();
      expect(opened, 0);
      semantics.dispose();
    },
  );

  testWidgets('card variants fit at 320 px and text scale 1.3', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final PropertyService service = PropertyService(
      ApiClient(Dio(), const AppConfig()),
    );
    final FavoritesController favorites = FavoritesController(service);
    addTearDown(favorites.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: <SingleChildWidget>[
          Provider<PropertyService>.value(value: service),
          ChangeNotifierProvider<FavoritesController>.value(value: favorites),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: ListView(
              children: <Widget>[
                PropertyCard.grid(property: property(), onTap: () {}),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
