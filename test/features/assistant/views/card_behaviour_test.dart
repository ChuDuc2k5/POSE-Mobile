import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/theme/app_colors.dart';
import 'package:pose_mobile/features/appointment/services/appointment_service.dart';
import 'package:pose_mobile/features/appointment/views/booking_sheet.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_action_card.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_cards.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_property_card.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_related.dart';
import 'package:pose_mobile/features/property/controllers/favorites_controller.dart';
import 'package:pose_mobile/features/property/models/property.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';
import 'package:pose_mobile/features/property/views/widgets/property_image.dart';
import 'package:pose_mobile/core/widgets/hover_lift.dart';
import 'package:pose_mobile/core/widgets/primary_button.dart';
import 'package:pose_mobile/core/widgets/secondary_button.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../support/test_doubles.dart';

class _Review4Backend {
  _Review4Backend({Iterable<String> saved = const <String>[]})
    : saved = saved.toSet() {
    adapter = FakeHttpAdapter(_handle);
    final Dio dio = Dio()..httpClientAdapter = adapter;
    final ApiClient client = ApiClient(dio, const AppConfig());
    propertyService = PropertyService(client);
    favorites = FavoritesController(propertyService);
    appointments = AppointmentService(client);
  }

  final Set<String> saved;
  late final FakeHttpAdapter adapter;
  late final PropertyService propertyService;
  late final FavoritesController favorites;
  late final AppointmentService appointments;
  bool failSave = false;
  Completer<ResponseBody>? pendingSave;

  Future<ResponseBody> _handle(RequestOptions request) async {
    if (request.path == '/customer/favorites/status') {
      return jsonResponse(<String, dynamic>{'ids': saved.toList()});
    }
    if (request.path.startsWith('/customer/favorites/')) {
      if (failSave) {
        return jsonResponse(<String, dynamic>{
          'message': 'Máy chủ từ chối lưu.',
        }, statusCode: 500);
      }
      final Completer<ResponseBody>? pending = pendingSave;
      if (pending != null) return pending.future;
      saved.add(request.path.split('/').last);
      return jsonResponse(<String, dynamic>{});
    }
    if (request.path == '/mobile/appointments/slots') {
      final String date =
          request.queryParameters['date'] as String? ?? '2026-12-22';
      return jsonResponse(<String, dynamic>{
        'date': date,
        'slots': <Map<String, dynamic>>[
          <String, dynamic>{
            'start': '${date}T08:00:00+07:00',
            'end': '${date}T09:00:00+07:00',
            'available': true,
          },
        ],
        'sales': <Map<String, dynamic>>[],
      });
    }
    if (request.path == '/ai/appointments') {
      return jsonResponse(<String, dynamic>{'sales_name': 'Lê Bình'});
    }
    return jsonResponse(<String, dynamic>{});
  }

  void dispose() => favorites.dispose();
}

Property _property({
  String id = 'p1',
  String name = 'Căn hộ trung tâm',
  Availability availability = Availability.available,
  double? price = 2500000000,
}) {
  return Property(
    id: id,
    code: 'P-$id',
    name: name,
    location: 'Quận 1',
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

ChatSource _source({
  int number = 1,
  String id = 'p1',
  String name = 'Căn hộ trung tâm',
}) {
  return ChatSource(
    number: number,
    property: _property(id: id, name: name),
  );
}

GoRouter _router(Widget child) {
  return GoRouter(
    initialLocation: '/',
    routes: <RouteBase>[
      GoRoute(path: '/', builder: (_, _) => child),
      GoRoute(
        path: '/properties/:id',
        builder: (_, GoRouterState state) =>
            Scaffold(body: Text('property:${state.pathParameters['id']}')),
      ),
    ],
  );
}

Future<GoRouter> _mount(
  WidgetTester tester,
  _Review4Backend backend,
  Widget child, {
  double width = 360,
  double scale = 1,
  bool disableAnimations = false,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 800));
  final GoRouter router = _router(
    MultiProvider(
      providers: <SingleChildWidget>[
        Provider<PropertyService>.value(value: backend.propertyService),
        ChangeNotifierProvider<FavoritesController>.value(
          value: backend.favorites,
        ),
        Provider<AppointmentService>.value(value: backend.appointments),
      ],
      child: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 800),
          textScaler: TextScaler.linear(scale),
          disableAnimations: disableAnimations,
        ),
        child: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pump();
  return router;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pumpAndSettle();
}

class _ReviewActionController extends ChatController {
  _ReviewActionController()
    : super(AssistantService(ApiClient(Dio(), const AppConfig())));
}

ChatAction _reviewAction(ChatActionState state) => ChatAction(
  id: 'a1',
  tool: 'appointment',
  summary: 'Đặt lịch xem căn hộ',
  state: state,
);

void main() {
  testWidgets('a carousel drag snaps to card edges, including reduced motion', (
    tester,
  ) async {
    for (final bool reduced in <bool>[false, true]) {
      final _Review4Backend backend = _Review4Backend();
      addTearDown(backend.dispose);
      await _mount(
        tester,
        backend,
        ChatPropertyCarousel(
          sources: <ChatSource>[
            _source(number: 1),
            _source(number: 2, id: 'p2'),
            _source(number: 3, id: 'p3'),
          ],
        ),
        disableAnimations: reduced,
      );
      final Finder scroll = find.byType(SingleChildScrollView);
      await tester.drag(scroll, const Offset(-200, 0));
      await _settle(tester);
      final ScrollController controller = tester
          .widget<SingleChildScrollView>(scroll)
          .controller!;
      expect(controller.offset, closeTo(290, 1));
      controller.jumpTo(0);
      await tester.pump();
      await tester.drag(scroll, const Offset(-40, 0));
      await _settle(tester);
      expect(controller.offset, closeTo(0, 1));
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pump();
      expect(controller.offset, greaterThanOrEqualTo(580));
    }
  });

  testWidgets('b citation 3 of 4 reaches 580 and highlights card 3', (
    tester,
  ) async {
    final _Review4Backend backend = _Review4Backend();
    addTearDown(backend.dispose);
    final GlobalKey<ChatPropertyCarouselState> key =
        GlobalKey<ChatPropertyCarouselState>();
    await _mount(
      tester,
      backend,
      ChatPropertyCarousel(
        key: key,
        sources: <ChatSource>[
          _source(number: 1),
          _source(number: 2, id: 'p2'),
          _source(number: 3, id: 'p3'),
          _source(number: 4, id: 'p4'),
        ],
      ),
    );
    key.currentState!.showCitation(3);
    await _settle(tester);
    final ScrollController controller = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .controller!;
    expect(controller.offset, closeTo(580, 1));
    for (int index = 0; index < 4; index++) {
      final Finder card = find.byType(ChatPropertyCard).at(index);
      final Finder animated = find.descendant(
        of: card,
        matching: find.byType(AnimatedContainer),
      );
      AnimatedContainer? container;
      for (final Element element in animated.evaluate()) {
        final Widget widget = element.widget;
        if (widget is AnimatedContainer &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).border != null) {
          container = widget;
          break;
        }
      }
      expect(container, isNotNull);
      final BoxDecoration decoration = container!.decoration! as BoxDecoration;
      final Border border = decoration.border! as Border;
      expect(border.top.width, index == 2 ? 2 : 1);
      expect(border.top.color, index == 2 ? AppColors.accent : AppColors.line);
    }
  });

  testWidgets('c photo, name, arrow and related row route once and reopen', (
    tester,
  ) async {
    final _Review4Backend backend = _Review4Backend();
    addTearDown(backend.dispose);
    DateTime now = DateTime.utc(2026, 1, 1);
    final GoRouter router = await _mount(
      tester,
      backend,
      ChatPropertyCard(source: _source(), highlighted: false, clock: () => now),
    );
    final SemanticsHandle semantics = tester.ensureSemantics();
    await tester.tap(find.byType(PropertyImage));
    await _settle(tester);
    expect(find.text('property:p1'), findsOneWidget);
    router.go('/');
    await _settle(tester);
    now = now.add(const Duration(seconds: 1));
    await tester.tap(find.text('Căn hộ trung tâm'));
    await _settle(tester);
    expect(find.text('property:p1'), findsOneWidget);
    router.go('/');
    await _settle(tester);
    now = now.add(const Duration(seconds: 1));
    await tester.tap(find.bySemanticsLabel('Mở chi tiết căn này'));
    await _settle(tester);
    expect(find.text('property:p1'), findsOneWidget);
    router.go('/');
    await _settle(tester);
    now = now.add(const Duration(seconds: 1));
    await tester.tap(find.text('Căn hộ trung tâm'));
    await tester.tap(find.text('Căn hộ trung tâm'));
    await _settle(tester);
    expect(find.text('property:p1'), findsOneWidget);
    router.go('/');
    await _settle(tester);
    now = now.add(const Duration(seconds: 1));
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: _router(
          MultiProvider(
            providers: <SingleChildWidget>[
              Provider<PropertyService>.value(value: backend.propertyService),
              ChangeNotifierProvider<FavoritesController>.value(
                value: backend.favorites,
              ),
              Provider<AppointmentService>.value(value: backend.appointments),
            ],
            child: RelatedPropertyRows(
              sources: <ChatSource>[_source()],
              clock: () => now,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Căn hộ trung tâm'));
    await tester.tap(find.text('Căn hộ trung tâm'));
    await _settle(tester);
    expect(find.text('property:p1'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets(
    'd heart uses the real favourites request and rolls back errors',
    (tester) async {
      final _Review4Backend backend = _Review4Backend();
      addTearDown(backend.dispose);
      await _mount(
        tester,
        backend,
        ChatPropertyCard(source: _source(), highlighted: false),
      );
      await tester.tap(find.text('Lưu'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      final RequestOptions save = backend.adapter.requests.last;
      expect(save.method, 'PUT');
      expect(save.path, '/customer/favorites/p1');
      expect(save.data, isNull);
      expect(find.text('Đã lưu'), findsOneWidget);
      backend.favorites.clear();
      await tester.pump();
      backend.failSave = true;
      await tester.tap(find.text('Lưu'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Lưu'), findsOneWidget);
      expect(find.text('Máy chủ từ chối lưu.'), findsOneWidget);
      backend.failSave = false;
      unawaited(backend.favorites.toggle('p1'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump();
      expect(find.text('Đã lưu'), findsOneWidget);
    },
  );

  testWidgets('e same ids do not load twice but new ids do', (tester) async {
    final _Review4Backend backend = _Review4Backend();
    addTearDown(backend.dispose);
    final ValueNotifier<List<ChatSource>> sources =
        ValueNotifier<List<ChatSource>>(<ChatSource>[_source()]);
    addTearDown(sources.dispose);
    await _mount(
      tester,
      backend,
      ValueListenableBuilder<List<ChatSource>>(
        valueListenable: sources,
        builder: (_, List<ChatSource> value, _) =>
            ChatPropertyCarousel(sources: value),
      ),
    );
    await _settle(tester);
    int loads = backend.adapter.requests
        .where((RequestOptions r) => r.path == '/customer/favorites/status')
        .length;
    expect(loads, 1);
    sources.value = <ChatSource>[_source()];
    await _settle(tester);
    loads = backend.adapter.requests
        .where((RequestOptions r) => r.path == '/customer/favorites/status')
        .length;
    expect(loads, 1);
    sources.value = <ChatSource>[_source(), _source(id: 'p2', number: 2)];
    await _settle(tester);
    loads = backend.adapter.requests
        .where((RequestOptions r) => r.path == '/customer/favorites/status')
        .length;
    expect(loads, 2);
  });

  testWidgets('f booking buttons open one real sheet and reopen after close', (
    tester,
  ) async {
    final _Review4Backend backend = _Review4Backend();
    addTearDown(backend.dispose);
    await _mount(
      tester,
      backend,
      ChatPropertyCard(source: _source(), highlighted: false),
    );
    await tester.tap(find.text('Đặt lịch xem'));
    await tester.tap(find.text('Đặt lịch xem'));
    await tester.pump();
    expect(find.byType(BookingSheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(BookingSheet))).pop();
    await _settle(tester);
    await tester.tap(find.text('Đặt lịch xem'));
    await tester.pump();
    expect(find.byType(BookingSheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(BookingSheet))).pop();
    await _settle(tester);
    expect(
      backend.adapter.requests.any(
        (RequestOptions r) => r.path.contains('/ai/'),
      ),
      isFalse,
    );
  });

  testWidgets('f booking card opens once and reopens after close', (
    tester,
  ) async {
    final _Review4Backend backend = _Review4Backend();
    addTearDown(backend.dispose);
    await _mount(tester, backend, ChatBookingCard(property: _property()));
    await tester.tap(find.text('Chọn lịch xem'));
    await tester.tap(find.text('Chọn lịch xem'));
    await tester.pump();
    expect(find.byType(BookingSheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(BookingSheet))).pop();
    await _settle(tester);
    await tester.tap(find.text('Chọn lịch xem'));
    await tester.pump();
    expect(find.byType(BookingSheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(BookingSheet))).pop();
    await _settle(tester);
  });

  testWidgets('g navigation, favourites and booking avoid the ai endpoint', (
    tester,
  ) async {
    final _Review4Backend backend = _Review4Backend();
    addTearDown(backend.dispose);
    final GoRouter router = await _mount(
      tester,
      backend,
      ChatPropertyCard(source: _source(), highlighted: false),
    );
    await tester.tap(find.text('Căn hộ trung tâm'));
    await _settle(tester);
    router.go('/');
    await _settle(tester);
    await tester.tap(find.text('Lưu'));
    await _settle(tester);
    expect(
      backend.adapter.requests.any(
        (RequestOptions r) => r.path.contains('/ai/'),
      ),
      isFalse,
    );
  });

  testWidgets('h button labels stay readable at narrow widths and scales', (
    tester,
  ) async {
    for (final double width in <double>[280, 240]) {
      for (final double scale in <double>[1, 1.3]) {
        final _Review4Backend backend = _Review4Backend();
        addTearDown(backend.dispose);
        await _mount(
          tester,
          backend,
          ChatPropertyCard(source: _source(), highlighted: false),
          width: width,
          scale: scale,
        );
        for (final String label in <String>['Lưu', 'Đặt lịch xem']) {
          final RenderParagraph paragraph = tester
              .renderObject<RenderParagraph>(find.text(label));
          expect(paragraph.didExceedMaxLines, isFalse);
          expect(paragraph.didExceedMaxLines, isFalse);
          // No word is broken in the middle.
          expect(
            paragraph.getMinIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(paragraph.size.width + .5),
          );
        }

        final _Review4Backend savedBackend = _Review4Backend();
        addTearDown(savedBackend.dispose);
        await _mount(
          tester,
          savedBackend,
          ChatPropertyCard(source: _source(), highlighted: false),
          width: width,
          scale: scale,
        );
        unawaited(savedBackend.favorites.toggle('p1'));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump();
        final RenderParagraph savedLabel = tester.renderObject<RenderParagraph>(
          find.text('Đã lưu'),
        );
        expect(savedLabel.didExceedMaxLines, isFalse);

        final _Review4Backend busyBackend = _Review4Backend();
        addTearDown(busyBackend.dispose);
        busyBackend.pendingSave = Completer<ResponseBody>();
        await _mount(
          tester,
          busyBackend,
          ChatPropertyCard(source: _source(), highlighted: false),
          width: width,
          scale: scale,
        );
        await tester.tap(find.text('Lưu'));
        await tester.pump();
        final RenderParagraph busyLabel = tester.renderObject<RenderParagraph>(
          find.text('Đang lưu…'),
        );
        expect(busyLabel.didExceedMaxLines, isFalse);
        busyBackend.pendingSave!.complete(jsonResponse(<String, dynamic>{}));
        await _settle(tester);
      }
    }
  });

  testWidgets('i short and long card names align their buttons', (
    tester,
  ) async {
    final _Review4Backend backend = _Review4Backend();
    addTearDown(backend.dispose);
    await _mount(
      tester,
      backend,
      ChatPropertyCarousel(
        sources: <ChatSource>[
          _source(name: 'Ngắn'),
          _source(id: 'p2', number: 2, name: 'A' * 90),
        ],
      ),
    );
    await _settle(tester);
    final List<Finder> buttons = <Finder>[
      find.byType(PrimaryButton),
      find.byType(SecondaryButton),
    ];
    for (final Finder finder in buttons) {
      expect(
        tester.getTopLeft(finder.at(0)).dy,
        closeTo(tester.getTopLeft(finder.at(1)).dy, 1),
      );
    }
  });

  testWidgets('j hover changes the card and related row paint', (tester) async {
    final _Review4Backend backend = _Review4Backend();
    addTearDown(backend.dispose);
    await _mount(
      tester,
      backend,
      Column(
        children: <Widget>[
          SizedBox(
            height: 400,
            child: ChatPropertyCard(source: _source(), highlighted: false),
          ),
          const SizedBox(height: 8),
          RelatedPropertyRows(sources: <ChatSource>[_source()]),
        ],
      ),
    );
    final Finder lifts = find.byType(HoverLift);
    final Finder cardLift = lifts.at(0);
    final Finder relatedLift = lifts.at(1);
    final AnimatedContainer before = tester.widget<AnimatedContainer>(
      find
          .descendant(of: cardLift, matching: find.byType(AnimatedContainer))
          .first,
    );
    final TestGesture gesture = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await gesture.addPointer(location: tester.getCenter(cardLift));
    await tester.pump(const Duration(milliseconds: 250));
    final AnimatedContainer after = tester.widget<AnimatedContainer>(
      find
          .descendant(of: cardLift, matching: find.byType(AnimatedContainer))
          .first,
    );
    expect(
      (after.decoration! as BoxDecoration).boxShadow?.length ?? 0,
      greaterThan((before.decoration! as BoxDecoration).boxShadow?.length ?? 0),
    );
    await gesture.moveTo(tester.getCenter(relatedLift));
    await tester.pump(const Duration(milliseconds: 250));
    final AnimatedContainer relatedAfter = tester.widget<AnimatedContainer>(
      find
          .descendant(of: relatedLift, matching: find.byType(AnimatedContainer))
          .first,
    );
    expect(
      (relatedAfter.decoration! as BoxDecoration).boxShadow?.length ?? 0,
      greaterThan(0),
    );
    await gesture.removePointer();
  });

  testWidgets('k action cross-fades buttons into the result', (tester) async {
    final ValueNotifier<ChatAction> action = ValueNotifier<ChatAction>(
      _reviewAction(ChatActionState.pending),
    );
    addTearDown(action.dispose);
    final _ReviewActionController controller = _ReviewActionController();
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<ChatAction>(
          valueListenable: action,
          builder: (_, ChatAction value, _) =>
              ChatActionCard(action: value, controller: controller),
        ),
      ),
    );
    await tester.pump();
    action.value = _reviewAction(ChatActionState.confirmed);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Xác nhận'), findsOneWidget);
    expect(find.text('Đã xác nhận'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Xác nhận'), findsNothing);
    expect(find.text('Đã xác nhận'), findsOneWidget);
  });

  testWidgets('a reduced-motion citation jumps to the requested card', (
    tester,
  ) async {
    final _Review4Backend backend = _Review4Backend();
    addTearDown(backend.dispose);
    final GlobalKey<ChatPropertyCarouselState> key =
        GlobalKey<ChatPropertyCarouselState>();
    await _mount(
      tester,
      backend,
      ChatPropertyCarousel(
        key: key,
        sources: <ChatSource>[
          _source(number: 1),
          _source(number: 2, id: 'p2'),
        ],
      ),
      disableAnimations: true,
    );
    key.currentState!.showCitation(2);
    await tester.pump();
    final ScrollController scroll = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .controller!;
    expect(scroll.offset, closeTo(290, 1));
    expect(
      tester
          .widget<ChatPropertyCard>(find.byType(ChatPropertyCard).at(1))
          .highlighted,
      isTrue,
    );
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('b unavailable property disables the booking button', (
    tester,
  ) async {
    final _Review4Backend backend = _Review4Backend();
    addTearDown(backend.dispose);
    await _mount(
      tester,
      backend,
      ChatPropertyCard(
        source: ChatSource(
          property: _property(availability: Availability.sold),
        ),
        highlighted: false,
      ),
    );
    expect(find.text('Đã bán'), findsWidgets);
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNull,
    );
  });

  testWidgets('d failed favourite removal restores the saved state', (
    tester,
  ) async {
    final _Review4Backend backend = _Review4Backend(saved: <String>['p1']);
    addTearDown(backend.dispose);
    await _mount(
      tester,
      backend,
      ChatPropertyCarousel(sources: <ChatSource>[_source()]),
    );
    await _settle(tester);
    backend.failSave = true;
    await tester.tap(find.text('Đã lưu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Đã lưu'), findsOneWidget);
    expect(find.text('Máy chủ từ chối lưu.'), findsOneWidget);
  });

  testWidgets('e reordering the same property ids does not reload', (
    tester,
  ) async {
    final _Review4Backend backend = _Review4Backend();
    addTearDown(backend.dispose);
    final ValueNotifier<List<ChatSource>> sources =
        ValueNotifier<List<ChatSource>>(<ChatSource>[
          _source(number: 1),
          _source(number: 2, id: 'p2'),
        ]);
    addTearDown(sources.dispose);
    await _mount(
      tester,
      backend,
      ValueListenableBuilder<List<ChatSource>>(
        valueListenable: sources,
        builder: (_, List<ChatSource> value, _) =>
            ChatPropertyCarousel(sources: value),
      ),
    );
    await _settle(tester);
    sources.value = <ChatSource>[
      _source(number: 2, id: 'p2'),
      _source(number: 1),
    ];
    await _settle(tester);
    expect(
      backend.adapter.requests
          .where(
            (RequestOptions request) =>
                request.path == '/customer/favorites/status',
          )
          .length,
      1,
    );
  });

  testWidgets('f unavailable booking card has no active booking action', (
    tester,
  ) async {
    final _Review4Backend backend = _Review4Backend();
    addTearDown(backend.dispose);
    await _mount(
      tester,
      backend,
      ChatBookingCard(property: _property(availability: Availability.sold)),
    );
    expect(find.text('Chọn lịch xem'), findsNothing);
    expect(find.text('Đã bán'), findsOneWidget);
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNull,
    );
  });

  testWidgets('h related rows show contact and availability labels', (
    tester,
  ) async {
    final _Review4Backend backend = _Review4Backend();
    addTearDown(backend.dispose);
    await _mount(
      tester,
      backend,
      RelatedPropertyRows(
        sources: <ChatSource>[
          ChatSource(
            property: _property(price: null, availability: Availability.sold),
          ),
        ],
      ),
    );
    expect(find.text('Liên hệ'), findsOneWidget);
    expect(find.text('Đã bán'), findsOneWidget);
  });

  testWidgets('k failed action exposes its retry controls and message', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatActionCard(
            action: ChatAction(
              id: 'a1',
              tool: 'appointment',
              summary: 'Đặt lịch xem căn hộ',
              state: ChatActionState.failed,
              message: 'Máy chủ bận.',
            ),
            controller: _ReviewActionController(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      find.text('Chưa thực hiện được. Vui lòng thử lại.\nMáy chủ bận.'),
      findsOneWidget,
    );
    expect(find.text('Xác nhận'), findsOneWidget);
    expect(find.text('Huỷ'), findsOneWidget);
  });
}
