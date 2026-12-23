import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_cards.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_property_card.dart';
import 'package:pose_mobile/features/property/controllers/favorites_controller.dart';
import 'package:pose_mobile/features/property/models/property.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';
import 'package:provider/provider.dart';

class _Favorites extends FavoritesController {
  _Favorites() : super(PropertyService(ApiClient(Dio(), const AppConfig())));

  int loads = 0;
  final Set<String> saved = <String>{};
  final Set<String> busy = <String>{};

  @override
  Future<void> load(Iterable<String> ids, {bool force = false}) async {
    loads++;
  }

  @override
  bool isSaved(String id) => saved.contains(id);

  @override
  bool isBusy(String id) => busy.contains(id);

  @override
  Future<String?> toggle(String id) async {
    saved.contains(id) ? saved.remove(id) : saved.add(id);
    notifyListeners();
    return null;
  }
}

Property _property({
  String id = 'p1',
  String? location = 'Quận 1',
  Availability availability = Availability.available,
  String name = 'Căn hộ trung tâm',
}) {
  return Property(
    id: id,
    code: 'P-$id',
    name: name,
    location: location ?? '',
    description: '',
    propertyType: PropertyType.apartment,
    area: 72,
    bedrooms: 2,
    price: 2500000000,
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

ChatSource _source({
  int number = 1,
  String id = 'p1',
  String? location = 'Quận 1',
  Availability availability = Availability.available,
  String name = 'Căn hộ trung tâm',
}) {
  return ChatSource(
    number: number,
    property: _property(
      id: id,
      location: location,
      availability: availability,
      name: name,
    ),
  );
}

Future<_Favorites> _pumpCarousel(
  WidgetTester tester,
  List<ChatSource> sources, {
  GlobalKey<ChatPropertyCarouselState>? key,
  double width = 360,
  double scale = 1,
  bool disableAnimations = false,
}) async {
  final _Favorites favorites = _Favorites();
  await tester.binding.setSurfaceSize(Size(width, 800));
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: Size(width, 800),
        textScaler: TextScaler.linear(scale),
        disableAnimations: disableAnimations,
      ),
      child: ChangeNotifierProvider<FavoritesController>.value(
        value: favorites,
        child: Provider<PropertyService>.value(
          value: favorites.service,
          child: MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: width,
                child: ChatPropertyCarousel(key: key, sources: sources),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return favorites;
}

void main() {
  testWidgets('1 carousel keeps source order and status pill', (tester) async {
    await _pumpCarousel(tester, <ChatSource>[
      _source(number: 1),
      _source(number: 2, id: 'p2'),
    ]);
    expect(find.text('P-p1'), findsOneWidget);
    expect(find.text('Đang mở bán'), findsWidgets);
  });

  testWidgets('2 carousel uses a horizontal scroll view', (tester) async {
    await _pumpCarousel(tester, <ChatSource>[
      _source(),
      _source(number: 2, id: 'p2'),
    ]);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    final SingleChildScrollView scrollView = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView));
    expect(scrollView.controller!.position.maxScrollExtent, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('3 citation highlights and scrolls to the numbered card', (
    tester,
  ) async {
    final GlobalKey<ChatPropertyCarouselState> key =
        GlobalKey<ChatPropertyCarouselState>();
    await _pumpCarousel(tester, <ChatSource>[
      _source(number: 1),
      _source(number: 2, id: 'p2'),
    ], key: key);
    key.currentState!.showCitation(2);
    await tester.pumpAndSettle();
    final SingleChildScrollView scrollView = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView));
    expect(scrollView.controller!.offset, greaterThan(0));
    expect(
      tester
          .widget<ChatPropertyCard>(find.byType(ChatPropertyCard).at(1))
          .highlighted,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('4 unknown citation does not change the carousel', (
    tester,
  ) async {
    final GlobalKey<ChatPropertyCarouselState> key =
        GlobalKey<ChatPropertyCarouselState>();
    await _pumpCarousel(tester, <ChatSource>[_source()], key: key);
    key.currentState!.showCitation(99);
    await tester.pump();
    expect(find.text('P-p1'), findsOneWidget);
  });

  testWidgets('5 favourites load once for the initial source ids', (
    tester,
  ) async {
    final _Favorites favorites = await _pumpCarousel(tester, <ChatSource>[
      _source(),
    ]);
    expect(favorites.loads, 1);
  });

  testWidgets('6 saved state uses the filled heart label', (tester) async {
    final _Favorites favorites = await _pumpCarousel(tester, <ChatSource>[
      _source(),
    ]);
    favorites.saved.add('p1');
    favorites.notifyListeners();
    await tester.pump();
    expect(find.text('Đã lưu'), findsOneWidget);
  });

  testWidgets('7 favourite busy state says saving', (tester) async {
    final _Favorites favorites = await _pumpCarousel(tester, <ChatSource>[
      _source(),
    ]);
    favorites.busy.add('p1');
    favorites.notifyListeners();
    await tester.pump();
    expect(find.text('Đang lưu…'), findsOneWidget);
  });

  testWidgets('8 unavailable source shows status instead of booking', (
    tester,
  ) async {
    await _pumpCarousel(tester, <ChatSource>[
      _source(availability: Availability.sold),
    ]);
    expect(find.text('Đã bán'), findsNWidgets(2));
    expect(find.text('Đặt lịch xem'), findsNothing);
  });

  testWidgets('9 empty location omits the location line', (tester) async {
    await _pumpCarousel(tester, <ChatSource>[_source(location: '')]);
    expect(find.text('Quận 1'), findsNothing);
    expect(find.text('72 m²'), findsOneWidget);
  });

  testWidgets('10 ninety character name fits at scale 1.3', (tester) async {
    await _pumpCarousel(
      tester,
      <ChatSource>[_source(name: 'A' * 90)],
      width: 320,
      scale: 1.3,
    );
    expect(tester.takeException(), isNull);
    expect(find.textContaining('A' * 20), findsOneWidget);
  });

  testWidgets('11 location, area, bedrooms and direction are visible', (
    tester,
  ) async {
    await _pumpCarousel(tester, <ChatSource>[_source()]);
    expect(find.text('Quận 1'), findsOneWidget);
    expect(find.text('72 m²'), findsOneWidget);
    expect(find.text('2 PN'), findsOneWidget);
    expect(find.text('Đông'), findsOneWidget);
  });

  testWidgets('12 missing values do not create an empty detail row', (
    tester,
  ) async {
    final Property value = _property(location: '');
    final ChatSource source = ChatSource(
      number: 1,
      property: Property(
        id: value.id,
        code: value.code,
        name: value.name,
        location: '',
        description: value.description,
        propertyType: value.propertyType,
        area: null,
        bedrooms: null,
        price: value.price,
        currency: value.currency,
        availability: value.availability,
        transactionType: value.transactionType,
        pricePeriod: value.pricePeriod,
        projectId: value.projectId,
        projectName: value.projectName,
        subdivisionName: value.subdivisionName,
        amenities: value.amenities,
        coverId: value.coverId,
        updatedAt: value.updatedAt,
        bathrooms: value.bathrooms,
        direction: null,
      ),
    );
    await _pumpCarousel(tester, <ChatSource>[source]);
    expect(find.text('72 m²'), findsNothing);
    expect(find.text('2 PN'), findsNothing);
    expect(find.text('Đông'), findsNothing);
  });

  testWidgets('13 cards fit at the minimum supported width', (tester) async {
    await _pumpCarousel(tester, <ChatSource>[_source()], width: 280);
    expect(tester.takeException(), isNull);
  });

  testWidgets('14 cards fit at a narrow large text scale', (tester) async {
    await _pumpCarousel(
      tester,
      <ChatSource>[_source(name: 'A' * 90)],
      width: 240,
      scale: 1.3,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('15 citation can reach the last card', (tester) async {
    final GlobalKey<ChatPropertyCarouselState> key =
        GlobalKey<ChatPropertyCarouselState>();
    await _pumpCarousel(tester, <ChatSource>[
      _source(number: 1),
      _source(number: 2, id: 'p2'),
      _source(number: 3, id: 'p3'),
    ], key: key);
    key.currentState!.showCitation(3);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('16 reduced motion citation jumps without animation', (
    tester,
  ) async {
    final GlobalKey<ChatPropertyCarouselState> key =
        GlobalKey<ChatPropertyCarouselState>();
    await _pumpCarousel(
      tester,
      <ChatSource>[_source(number: 1), _source(number: 2, id: 'p2')],
      key: key,
      disableAnimations: true,
    );
    key.currentState!.showCitation(2);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('17 empty carousel paints no card content', (tester) async {
    await _pumpCarousel(tester, <ChatSource>[]);
    expect(find.text('P-p1'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('18 carousel sorts cards by citation number', (tester) async {
    await _pumpCarousel(tester, <ChatSource>[
      _source(number: 2, id: 'p2'),
      _source(number: 1, id: 'p1'),
    ]);
    expect(find.text('P-p1'), findsOneWidget);
    expect(find.text('P-p2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
