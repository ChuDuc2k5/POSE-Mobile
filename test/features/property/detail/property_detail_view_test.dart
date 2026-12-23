import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/theme/app_colors.dart';
import 'package:pose_mobile/features/property/controllers/favorites_controller.dart';
import 'package:pose_mobile/features/property/controllers/property_detail_controller.dart';
import 'package:pose_mobile/features/property/models/property.dart';
import 'package:pose_mobile/features/property/models/property_detail.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';
import 'package:pose_mobile/features/property/views/property_detail_view.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../support/property_image_test_support.dart';

const String viewPropertyId = '22222222-2222-4222-8222-222222222222';

PropertyDetail sampleDetail() {
  return PropertyDetail.fromJson(<String, dynamic>{
    'item': <String, dynamic>{
      'id': viewPropertyId,
      'code': 'TRV-AUR-0212',
      'name': 'Căn hộ\n  Aurora',
      'location': '1 Nguyễn Lương Bằng, Tân Phú, Quận 7',
      'description':
          'Dòng một\nDòng hai\nDòng ba\nDòng bốn\nDòng năm\nDòng sáu\nDòng bảy',
      'property_type': 'Apartment',
      'area': 73,
      'bedrooms': 2,
      'price': 4850000000,
      'currency': 'VND',
      'availability': 'Available',
      'transaction_type': 'Sale',
      'price_period': 'Total',
      'updated_at': '2026-12-20T00:00:00Z',
    },
    'details': <String, dynamic>{
      'bathrooms': 2,
      'direction': 'Đông Nam',
      'floor': 12,
      'floors': 32,
      'legal': 'Sổ hồng',
      'furniture': 'Cơ bản',
    },
    'amenities': <dynamic>[
      <String, dynamic>{'key': 'pool', 'label': 'Hồ bơi'},
    ],
    'project': <String, dynamic>{'id': 'aurora', 'name': 'The Aurora'},
    'media': <dynamic>[
      <String, dynamic>{'id': 'image-1', 'name': 'Ảnh 1', 'sort_order': 1},
    ],
    'documents': <dynamic>[
      <String, dynamic>{'id': 'document-1', 'name': 'Mặt bằng'},
    ],
  });
}

void main() {
  testWidgets('renders the detail facts and injects share at 320 px', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final PropertyService service = PropertyService(
      ApiClient(Dio(), const AppConfig()),
    );
    final FavoritesController favorites = FavoritesController(service);
    final PropertyDetailController controller =
        PropertyDetailController(service)
          ..detail = sampleDetail()
          ..status = PropertyDetailStatus.loaded;
    addTearDown(favorites.dispose);
    addTearDown(controller.dispose);

    String? sharedText;
    Rect? sharedOrigin;
    await tester.pumpWidget(
      testPropertyImageScope(
        child: MultiProvider(
          providers: <SingleChildWidget>[
            Provider<PropertyService>.value(value: service),
            ChangeNotifierProvider<FavoritesController>.value(value: favorites),
          ],
          child: MaterialApp(
            home: PropertyDetailView(
              id: viewPropertyId,
              controller: controller,
              shareProperty: (String text, Rect origin) async {
                sharedText = text;
                sharedOrigin = origin;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Căn hộ Aurora'), findsOneWidget);
    expect(find.text('GIÁ CÔNG BỐ'), findsOneWidget);
    expect(find.text('4,85 tỷ'), findsOneWidget);
    expect(find.text('The Aurora'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.bySemanticsLabel('Chia sẻ bất động sản'));
    await tester.pump();
    expect(sharedText, contains('Căn hộ Aurora'));
    expect(
      sharedText,
      contains('https://terava.vercel.app/properties/$viewPropertyId'),
    );
    expect(sharedOrigin, isNotNull);

    expect(find.text('Xem thêm'), findsOneWidget);
  });

  testWidgets('horizontal image paging does not turn on the compact bar', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final PropertyService service = PropertyService(
      ApiClient(Dio(), const AppConfig()),
    );
    final PropertyDetailController controller =
        PropertyDetailController(service)
          ..detail = detailVariant(imageCount: 2)
          ..status = PropertyDetailStatus.loaded;
    addTearDown(controller.dispose);
    final FavoritesController favorites = FavoritesController(service);
    addTearDown(favorites.dispose);

    await tester.pumpWidget(
      testPropertyImageScope(
        child: MultiProvider(
          providers: <SingleChildWidget>[
            Provider<PropertyService>.value(value: service),
            ChangeNotifierProvider<FavoritesController>.value(value: favorites),
          ],
          child: MaterialApp(
            home: PropertyDetailView(
              id: viewPropertyId,
              controller: controller,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    final AnimatedContainer topBar = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey<String>('property-detail-top-bar')),
    );
    expect((topBar.decoration as BoxDecoration?)?.color, Colors.transparent);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -420));
    await tester.pumpAndSettle();
    final AnimatedContainer compactBar = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey<String>('property-detail-top-bar')),
    );
    expect((compactBar.decoration as BoxDecoration?)?.color, AppColors.surface);
  });

  testWidgets('description button is hidden when six measured lines fit', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final PropertyService service = PropertyService(
      ApiClient(Dio(), const AppConfig()),
    );
    final PropertyDetailController controller =
        PropertyDetailController(service)
          ..detail = detailVariant(
            description:
                'Dòng một\nDòng hai\nDòng ba\nDòng bốn\nDòng năm\nDòng sáu',
          )
          ..status = PropertyDetailStatus.loaded;
    addTearDown(controller.dispose);
    final FavoritesController favorites = FavoritesController(service);
    addTearDown(favorites.dispose);

    await tester.pumpWidget(
      testPropertyImageScope(
        child: MultiProvider(
          providers: <SingleChildWidget>[
            Provider<PropertyService>.value(value: service),
            ChangeNotifierProvider<FavoritesController>.value(value: favorites),
          ],
          child: MaterialApp(
            home: PropertyDetailView(
              id: viewPropertyId,
              controller: controller,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Xem thêm'), findsNothing);
  });

  testWidgets('reserved availability uses muted status styling', (
    WidgetTester tester,
  ) async {
    final PropertyService service = PropertyService(
      ApiClient(Dio(), const AppConfig()),
    );
    final PropertyDetailController controller =
        PropertyDetailController(service)
          ..detail = detailVariant(availability: 'Reserved')
          ..status = PropertyDetailStatus.loaded;
    addTearDown(controller.dispose);
    final FavoritesController favorites = FavoritesController(service);
    addTearDown(favorites.dispose);

    await tester.pumpWidget(
      testPropertyImageScope(
        child: MultiProvider(
          providers: <SingleChildWidget>[
            Provider<PropertyService>.value(value: service),
            ChangeNotifierProvider<FavoritesController>.value(value: favorites),
          ],
          child: MaterialApp(
            home: PropertyDetailView(
              id: viewPropertyId,
              controller: controller,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Text pill = tester.widget<Text>(find.text('Đã giữ chỗ').first);
    expect(pill.style?.color, AppColors.muted);
  });
}

PropertyDetail detailVariant({
  String description = '',
  String availability = 'Available',
  int imageCount = 0,
}) {
  final Property base = sampleDetail().item;
  final Property item = Property.fromJson(<String, dynamic>{
    'id': base.id,
    'code': base.code,
    'name': base.name,
    'location': base.location,
    'description': description,
    'property_type': 'Apartment',
    'area': base.area,
    'bedrooms': base.bedrooms,
    'price': base.price,
    'currency': base.currency,
    'availability': availability,
    'transaction_type': 'Sale',
    'price_period': 'Total',
  });
  return PropertyDetail(
    item: item,
    details: sampleDetail().details,
    amenities: const <Amenity>[],
    project: null,
    media: <PropertyMedia>[
      for (int index = 0; index < imageCount; index++)
        PropertyMedia(id: 'image-$index', name: 'Ảnh $index'),
    ],
    documents: const <PropertyMedia>[],
  );
}
