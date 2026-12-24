// Acceptance cases for photos in the assistant, on the real chat page.
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/controllers/history_controller.dart';
import 'package:pose_mobile/features/assistant/models/photo_chat_models.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';
import 'package:pose_mobile/features/assistant/services/photo_picker.dart';
import 'package:pose_mobile/features/assistant/services/photo_preparer.dart';
import 'package:pose_mobile/features/assistant/views/assistant_view.dart';
import 'package:pose_mobile/features/property/controllers/favorites_controller.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';

import '../views/test_doubles.dart' show TestHistoryController;

const Map<String, dynamic> _home = <String, dynamic>{
  'image': 1,
  'is_property': true,
  'readable': true,
  'code': null,
  'title': 'Căn hộ Quận 7',
  'transaction_type': 'Sale',
  'property_type': 'Apartment',
  'price_vnd': 5234567000,
  'area_m2': 70.55,
  'bedrooms': 2,
  'location': 'Quận 7',
  'legal': null,
};

const Map<String, dynamic> _blurred = <String, dynamic>{
  'image': 2,
  'is_property': true,
  'readable': false,
  'code': null,
  'title': null,
  'transaction_type': null,
  'property_type': null,
  'price_vnd': null,
  'area_m2': null,
  'bedrooms': null,
  'location': null,
  'legal': null,
};

Map<String, dynamic> _column(
  int number, {
  String origin = 'image',
  String? id,
  Map<String, dynamic> more = const <String, dynamic>{},
}) => <String, dynamic>{
  'number': number,
  'images': <int>[number],
  'origin': origin,
  'property_id': id,
  'title': 'Căn hộ số $number có một cái tên rất dài để thử xuống dòng',
  'price': 5200000000,
  'transaction_type': 'Sale',
  'area': 70,
  'price_per_m2': 74285714,
  'bedrooms': 2,
  'location': 'Phường Tân Phong, Quận 7, Thành phố Hồ Chí Minh',
  'legal': null,
  'property_type': 'Apartment',
  ...more,
};

Map<String, dynamic> _property(String id, int number) => <String, dynamic>{
  'id': id,
  'code': 'TRV-$id',
  'name': 'Nhà $id',
  'price': 4850000000,
  'availability': 'Available',
  'transaction_type': 'Sale',
  'location': 'Thủ Đức',
  'property_type': 'Apartment',
  'area': 73,
  'bedrooms': 2,
  'number': number,
};

Map<String, dynamic> _reply({
  String status = 'ok',
  String relation = 'different',
  List<Map<String, dynamic>> listings = const <Map<String, dynamic>>[_home],
  List<Map<String, dynamic>>? columns,
  List<Map<String, dynamic>> highlights = const <Map<String, dynamic>>[],
  List<Map<String, dynamic>> sources = const <Map<String, dynamic>>[],
  List<Map<String, dynamic>> related = const <Map<String, dynamic>>[],
}) => <String, dynamic>{
  'session': <String, dynamic>{'id': 'session-1'},
  'status': status,
  'reply': 'Câu trả lời.',
  'listings': listings,
  'relation': relation,
  'comparison': columns == null
      ? null
      : <String, dynamic>{'columns': columns, 'highlights': highlights},
  'sources': sources,
  'related': related,
  'criteria': <String, dynamic>{},
  if (status == 'needs_grouping')
    'clarify': <String, dynamic>{
      'needed': true,
      'question': 'Đây là các căn khác nhau hay cùng một căn?',
      'options': <String>['Các căn khác nhau', 'Cùng một căn'],
    },
  'pending_actions': <dynamic>[],
};

class _Service extends AssistantService {
  _Service(this.answers) : super(ApiClient(Dio(), const AppConfig()));

  final List<Map<String, dynamic>> answers;
  final List<(int, String)> sent = <(int, String)>[];
  final List<Map<String, dynamic>> confirmed = <Map<String, dynamic>>[];
  int chats = 0;

  @override
  Future<Map<String, dynamic>> sendPhotos(
    List<ChatPhoto> photos, {
    String message = '',
    String? sessionId,
    CancelToken? cancelToken,
  }) async {
    sent.add((photos.length, message));
    return answers.removeAt(0);
  }

  @override
  Future<Map<String, dynamic>> confirmPhotos(
    Map<String, dynamic> body,
    CancelToken? cancelToken,
  ) async {
    confirmed.add(body);
    return answers.removeAt(0);
  }

  @override
  Future<ApiStream> chat(
    Map<String, dynamic> body, {
    required CancelToken cancelToken,
  }) async {
    chats++;
    return const ApiStream(json: <String, dynamic>{'reply': 'x'});
  }
}

class _Picker implements PhotoPicker {
  _Picker(this.count);

  int count;
  bool lostFails = false;

  @override
  bool get hasCamera => true;
  @override
  Future<Uint8List?> camera() async => Uint8List(9);
  @override
  Future<List<Uint8List>> gallery(int limit) async =>
      List<Uint8List>.generate(count, (int index) => Uint8List(index + 1));
  @override
  Future<List<Uint8List>> retrieveLostData() async =>
      lostFails ? throw UnimplementedError() : const <Uint8List>[];
}

class _Preparer extends PhotoPreparer {
  @override
  Future<ChatPhoto> preparePhoto(Uint8List bytes) async =>
      ChatPhoto(bytes: bytes, filename: 'a.jpg', contentType: 'image/jpeg');
}

class _Page {
  _Page(List<Map<String, dynamic>> answers, {int photos = 1})
    : service = _Service(answers),
      picker = _Picker(photos);

  final _Service service;
  final _Picker picker;
  late final ChatController chat = ChatController(
    service,
    instantResponses: true,
    photoPicker: picker,
    photoPreparer: _Preparer(),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (int step = 0; step < 12; step++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _open(
  WidgetTester tester,
  _Page page, {
  Size size = const Size(390, 1600),
  double scale = 1,
  double keyboard = 0,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ChatController>.value(value: page.chat),
        ChangeNotifierProvider<HistoryController>.value(
          value: TestHistoryController(),
        ),
        ChangeNotifierProvider<FavoritesController>(
          create: (_) => FavoritesController(
            PropertyService(ApiClient(Dio(), const AppConfig())),
          ),
        ),
      ],
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(scale),
            viewInsets: EdgeInsets.only(bottom: keyboard),
          ),
          child: const AssistantView(),
        ),
      ),
    ),
  );
  await _settle(tester);
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pump();
  await tester.tap(find.text(text).last);
  await _settle(tester);
}

Future<void> _press(WidgetTester tester, String label) async {
  final Finder target = find.bySemanticsLabel(label).last;
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await _settle(tester);
}

Future<void> _send(WidgetTester tester, {String text = 'Căn này sao?'}) async {
  await _press(tester, 'Gửi ảnh bất động sản');
  await _tap(tester, 'Chọn từ thư viện');
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
  await _press(tester, 'Gửi tin nhắn');
}

void main() {
  testWidgets('a phone without lost photos shows no notice and no tray', (
    WidgetTester tester,
  ) async {
    final _Page page = _Page(<Map<String, dynamic>>[]);
    page.picker.lostFails = true;
    await _open(tester, page);
    expect(page.chat.photoNotice, isNull);
    expect(page.chat.preparingPhotos, isFalse);
  });

  testWidgets('the grouping chips confirm and never start a text chat', (
    WidgetTester tester,
  ) async {
    final _Page page = _Page(<Map<String, dynamic>>[
      _reply(
        status: 'needs_grouping',
        relation: 'unsure',
        listings: <Map<String, dynamic>>[
          _home,
          _blurred,
          <String, dynamic>{..._home, 'image': 3},
        ],
      ),
      _reply(),
    ], photos: 3);
    await _open(tester, page);
    await _send(tester, text: 'So sánh giúp mình');
    expect(page.service.sent, <(int, String)>[(3, 'So sánh giúp mình')]);
    expect(find.text('Ảnh 2 bị mờ, mình chưa đọc được.'), findsOneWidget);
    expect(find.text('Thay ảnh 2'), findsOneWidget);
    await _tap(tester, 'Cùng một căn');
    expect(page.service.chats, 0);
    expect(page.service.confirmed.single['mode'], 'same');
    expect(page.service.confirmed.single['message'], 'So sánh giúp mình');
    expect(page.service.confirmed.single['listings'], hasLength(3));
  });

  testWidgets('unreadable photos offer another photo or a description', (
    WidgetTester tester,
  ) async {
    for (final String status in <String>['unreadable', 'not_property']) {
      final _Page page = _Page(<Map<String, dynamic>>[
        _reply(status: status, listings: <Map<String, dynamic>>[_blurred]),
      ]);
      await _open(tester, page);
      await _send(tester);
      expect(find.text('Gửi ảnh khác'), findsOneWidget);
      expect(find.text('Kiểm tra thông tin đọc được'), findsNothing);
      await _tap(tester, 'Nhập mô tả');
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
        isTrue,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('an answer without data shows only its text', (
    WidgetTester tester,
  ) async {
    final _Page page = _Page(<Map<String, dynamic>>[
      _reply(listings: const <Map<String, dynamic>>[]),
    ]);
    await _open(tester, page);
    await _send(tester);
    expect(find.text('Câu trả lời.'), findsOneWidget);
    expect(find.text('Kiểm tra thông tin đọc được'), findsNothing);
  });

  testWidgets('one home: the exact match and similar homes stay apart', (
    WidgetTester tester,
  ) async {
    final _Page page = _Page(<Map<String, dynamic>>[
      _reply(
        columns: <Map<String, dynamic>>[_column(1, origin: 'terava', id: 'A')],
        sources: <Map<String, dynamic>>[_property('A', 1)],
        related: <Map<String, dynamic>>[_property('B', 1)],
      ),
      _reply(
        columns: <Map<String, dynamic>>[_column(1)],
        related: <Map<String, dynamic>>[_property('C', 1)],
      ),
    ]);
    await _open(tester, page);
    await _send(tester);
    expect(find.text('Có trên TERAVA'), findsOneWidget);
    expect(find.text('Tương tự'), findsOneWidget);
    expect(find.text('Căn tương tự trên TERAVA'), findsOneWidget);
    page.chat.startNew();
    await _settle(tester);
    await _send(tester);
    expect(find.text('Có trên TERAVA'), findsNothing);
    expect(find.text('Tương tự'), findsOneWidget);
    expect(find.text('Căn tương tự trên TERAVA'), findsNothing);
  });

  testWidgets('the table keeps its criteria column and matches by number', (
    WidgetTester tester,
  ) async {
    final _Page page = _Page(<Map<String, dynamic>>[
      _reply(
        listings: <Map<String, dynamic>>[
          _home,
          _blurred,
          <String, dynamic>{..._home, 'image': 3},
        ],
        columns: <Map<String, dynamic>>[
          _column(1),
          _column(2, more: <String, dynamic>{'price': null, 'area': null}),
          _column(
            3,
            origin: 'terava',
            id: 'A',
            more: <String, dynamic>{'area': 82.5},
          ),
        ],
        highlights: <Map<String, dynamic>>[
          <String, dynamic>{'kind': 'largest_area', 'number': 3},
        ],
        sources: <Map<String, dynamic>>[_property('A', 3)],
        related: <Map<String, dynamic>>[_property('B', 1)],
      ),
    ], photos: 3);
    await _open(tester, page, size: const Size(320, 1900), scale: 1.3);
    await _send(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('74,3 tr/m²'), findsNWidgets(3));
    expect(find.text('Chưa có dữ liệu'), findsOneWidget);
    expect(find.text('Đặt lịch xem'), findsOneWidget);
    final Finder label = find.text('Diện tích').last;
    final Finder widest = find.text('82,5 m²');
    final double labelX = tester.getTopLeft(label).dx;
    final double cellX = tester.getTopLeft(widest).dx;
    expect(
      tester.getTopLeft(find.text('Rộng nhất')).dx,
      moreOrLessEquals(cellX),
    );
    await tester.drag(find.text('70 m²'), const Offset(-120, 0));
    await _settle(tester);
    expect(tester.getTopLeft(label).dx, moreOrLessEquals(labelX, epsilon: 1));
    expect(tester.getTopLeft(widest).dx, lessThan(cellX - 60));
    expect(find.text('Tương tự'), findsNothing);
    await _tap(tester, 'Tìm căn tương tự');
    expect(find.text('Tương tự'), findsOneWidget);
    expect(find.text('Tìm căn tương tự'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a bad photo is replaced in the tray and nothing is sent', (
    WidgetTester tester,
  ) async {
    final _Page page = _Page(<Map<String, dynamic>>[
      _reply(
        listings: <Map<String, dynamic>>[_home, _blurred],
        columns: <Map<String, dynamic>>[_column(1)],
      ),
    ], photos: 2);
    await _open(tester, page);
    await _send(tester, text: 'Xem giúp');
    await _tap(tester, 'Thay ảnh 2');
    await _tap(tester, 'Chụp ảnh');
    expect(page.chat.photos.map((ChatPhoto photo) => photo.bytes.length), <int>[
      1,
      9,
    ]);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Xem giúp',
    );
    expect(page.service.sent, hasLength(1));
  });

  testWidgets('the read card sends nothing when nothing changed', (
    WidgetTester tester,
  ) async {
    final _Page page = _Page(<Map<String, dynamic>>[
      _reply(columns: <Map<String, dynamic>>[_column(1)]),
    ]);
    await _open(tester, page, size: const Size(320, 1900), scale: 1.3);
    await _send(tester);
    await _tap(tester, 'Kiểm tra thông tin đọc được');
    expect(tester.takeException(), isNull);
    expect(find.text('5,23 tỷ'), findsOneWidget);
    for (final String field in <String>['giá', 'diện tích', 'hình thức']) {
      await _press(tester, 'Sửa $field');
    }
    await _tap(tester, 'Xác nhận');
    expect(page.service.confirmed, isEmpty);
    expect(find.text('Thông tin đọc được từ ảnh'), findsNothing);
  });

  testWidgets('the keyboard leaves the field being corrected in sight', (
    WidgetTester tester,
  ) async {
    final _Page page = _Page(<Map<String, dynamic>>[
      _reply(columns: <Map<String, dynamic>>[_column(1)]),
    ]);
    await _open(tester, page, size: const Size(390, 844));
    await _send(tester);
    await _tap(tester, 'Kiểm tra thông tin đọc được');
    await _press(tester, 'Sửa hình thức');
    await _tap(tester, 'Cho thuê');
    await _press(tester, 'Sửa giá');
    await _open(tester, page, size: const Size(390, 844), keyboard: 320);
    final Rect field = tester.getRect(find.byType(TextField).first);
    expect(field.top, greaterThan(100));
    expect(
      field.bottom,
      lessThan(tester.getRect(find.byType(TextField).last).top),
    );
  });

  testWidgets('photos of one home all take the corrected values', (
    WidgetTester tester,
  ) async {
    final _Page page = _Page(<Map<String, dynamic>>[
      _reply(
        relation: 'same',
        listings: <Map<String, dynamic>>[
          <String, dynamic>{..._home, 'transaction_type': null},
          _blurred,
          <String, dynamic>{..._home, 'image': 3, 'price_vnd': null},
        ],
        columns: <Map<String, dynamic>>[_column(1)],
      ),
      _reply(),
    ], photos: 3);
    await _open(tester, page);
    await _send(tester);
    await _tap(tester, 'Kiểm tra thông tin đọc được');
    expect(find.text('Bán'), findsNothing);
    await _press(tester, 'Sửa giá');
    final Finder editor = find.byType(TextField).first;
    await tester.enterText(editor, '5.2');
    await _tap(tester, 'Xác nhận');
    expect(page.service.confirmed, isEmpty);
    expect(find.text('Bạn ghi kèm đơn vị, ví dụ 5,2 tỷ.'), findsOneWidget);
    await tester.enterText(editor, '6,1 tỷ');
    await _tap(tester, 'Ảnh 3');
    expect(find.text('6,1 tỷ'), findsOneWidget);
    await _press(tester, 'Sửa phòng ngủ');
    await tester.enterText(find.byType(TextField).first, '');
    await _tap(tester, 'Xác nhận');
    final Map<String, dynamic> body = page.service.confirmed.single;
    final List<dynamic> listings = body['listings'] as List<dynamic>;
    expect(body['mode'], 'same');
    expect(listings.map((dynamic item) => (item as Map)['price_vnd']), <num?>[
      6100000000,
      null,
      6100000000,
    ]);
    expect(listings.map((dynamic item) => (item as Map)['bedrooms']), <int?>[
      null,
      null,
      null,
    ]);
  });
}
