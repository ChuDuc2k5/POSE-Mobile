import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_related.dart';
import 'package:pose_mobile/features/property/models/property.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';
import 'package:provider/provider.dart';

Property _property({
  String name = 'Căn hộ trung tâm',
  String location = 'Quận 1',
  double? price = 2500000000,
  Availability availability = Availability.available,
}) {
  return Property(
    id: 'p1',
    code: 'P-p1',
    name: name,
    location: location,
    description: '',
    propertyType: PropertyType.apartment,
    area: 72,
    bedrooms: 2,
    price: price,
    currency: 'VND',
    availability: availability,
    transactionType: TransactionType.sale,
    pricePeriod: 'Total',
    projectId: null,
    projectName: null,
    subdivisionName: null,
    amenities: '',
    coverId: null,
    updatedAt: null,
    bathrooms: 2,
    direction: 'Đông',
  );
}

Widget _shell(Widget child) {
  return Provider<PropertyService>.value(
    value: PropertyService(ApiClient(Dio(), const AppConfig())),
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  testWidgets('13 related heading and row content are visible', (tester) async {
    await tester.pumpWidget(
      _shell(
        RelatedPropertyRows(
          sources: <ChatSource>[ChatSource(property: _property())],
        ),
      ),
    );
    expect(find.text('Có thể bạn quan tâm'), findsOneWidget);
    expect(find.text('Căn hộ trung tâm'), findsOneWidget);
    expect(find.text('Quận 1'), findsOneWidget);
  });

  testWidgets('14 related row shows price in accent text', (tester) async {
    await tester.pumpWidget(
      _shell(
        RelatedPropertyRows(
          sources: <ChatSource>[ChatSource(property: _property())],
        ),
      ),
    );
    expect(find.text('2,5 tỷ'), findsOneWidget);
  });

  testWidgets('15 missing related price uses Liên hệ', (tester) async {
    await tester.pumpWidget(
      _shell(
        RelatedPropertyRows(
          sources: <ChatSource>[ChatSource(property: _property(price: null))],
        ),
      ),
    );
    expect(find.text('Liên hệ'), findsOneWidget);
  });

  testWidgets('16 missing cover renders the image placeholder', (tester) async {
    await tester.pumpWidget(
      _shell(
        RelatedPropertyRows(
          sources: <ChatSource>[ChatSource(property: _property())],
        ),
      ),
    );
    expect(find.byIcon(LucideIcons.building2), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('17 related row has a chevron and semantics label', (
    tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _shell(
        RelatedPropertyRows(
          sources: <ChatSource>[ChatSource(property: _property())],
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.bySemanticsLabel('Mở chi tiết Căn hộ trung tâm'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('18 booking card shows photo, name and price', (tester) async {
    await tester.pumpWidget(_shell(ChatBookingCard(property: _property())));
    expect(find.text('Căn hộ trung tâm'), findsOneWidget);
    expect(find.text('2,5 tỷ'), findsOneWidget);
    expect(find.text('Chọn lịch xem'), findsOneWidget);
  });

  testWidgets(
    '19 unavailable booking card shows its status and disables action',
    (tester) async {
      await tester.pumpWidget(
        _shell(
          ChatBookingCard(property: _property(availability: Availability.sold)),
        ),
      );
      expect(find.text('Đã bán'), findsOneWidget);
      expect(find.text('Chọn lịch xem'), findsNothing);
    },
  );

  testWidgets('20 related rows fit a narrow viewport without overflow', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(320, 800)),
        child: _shell(
          RelatedPropertyRows(
            sources: <ChatSource>[
              ChatSource(
                property: _property(name: 'A' * 90, location: ''),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('21 empty related sources paint nothing', (tester) async {
    await tester.pumpWidget(_shell(const RelatedPropertyRows(sources: [])));
    expect(find.text('Có thể bạn quan tâm'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('22 related rows omit an empty location', (tester) async {
    await tester.pumpWidget(
      _shell(
        RelatedPropertyRows(
          sources: <ChatSource>[ChatSource(property: _property(location: ''))],
        ),
      ),
    );
    expect(find.text('Quận 1'), findsNothing);
    expect(find.text('Căn hộ trung tâm'), findsOneWidget);
  });

  testWidgets('23 booking card uses the shared formatter for no price', (
    tester,
  ) async {
    await tester.pumpWidget(
      _shell(ChatBookingCard(property: _property(price: null))),
    );
    expect(find.text('Liên hệ'), findsOneWidget);
  });

  testWidgets('24 related rows handle a long name without overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      _shell(
        RelatedPropertyRows(
          sources: <ChatSource>[
            ChatSource(property: _property(name: 'A' * 90)),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('25 unavailable related property keeps its status text', (
    tester,
  ) async {
    await tester.pumpWidget(
      _shell(
        RelatedPropertyRows(
          sources: <ChatSource>[
            ChatSource(property: _property(availability: Availability.sold)),
          ],
        ),
      ),
    );
    expect(find.text('Đã bán'), findsOneWidget);
  });

  testWidgets('26 booking card omits the booking action when unavailable', (
    tester,
  ) async {
    await tester.pumpWidget(
      _shell(
        ChatBookingCard(property: _property(availability: Availability.sold)),
      ),
    );
    expect(find.text('Chọn lịch xem'), findsNothing);
    expect(find.text('Đã bán'), findsOneWidget);
  });
}
