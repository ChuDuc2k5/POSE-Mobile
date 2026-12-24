import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/models/photo_chat_models.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';
import 'package:pose_mobile/features/assistant/services/photo_picker.dart';
import 'package:pose_mobile/features/assistant/services/photo_preparer.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_composer.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_message.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_photo_message.dart';
import 'package:pose_mobile/features/assistant/views/widgets/photo_comparison.dart';

class _PhotoService extends Mock implements AssistantService {}

class _PhotoPicker implements PhotoPicker {
  _PhotoPicker(this.values, {this.cameraAvailable = true});

  List<Uint8List> values;
  final bool cameraAvailable;

  @override
  bool get hasCamera => cameraAvailable;

  @override
  Future<Uint8List?> camera() async => values.isEmpty ? null : values.first;

  @override
  Future<List<Uint8List>> gallery(int limit) async => values;

  @override
  Future<List<Uint8List>> retrieveLostData() async => const <Uint8List>[];
}

class _PhotoPreparer extends PhotoPreparer {
  @override
  Future<ChatPhoto> preparePhoto(Uint8List bytes) async =>
      ChatPhoto(bytes: bytes, filename: 'photo.jpg', contentType: 'image/jpeg');
}

ChatController _controller(_PhotoService service, _PhotoPicker picker) =>
    ChatController(
      service,
      instantResponses: true,
      photoPicker: picker,
      photoPreparer: _PhotoPreparer(),
    );

Map<String, dynamic> _answer({
  String status = 'ok',
  String reply = 'Đã đọc ảnh.',
  String relation = 'unsure',
  Map<String, dynamic>? comparison,
  Map<String, dynamic>? clarify,
}) => <String, dynamic>{
  'session': <String, dynamic>{'id': 'photo-session'},
  'status': status,
  'reply': reply,
  'relation': relation,
  'listings': <dynamic>[
    <String, dynamic>{
      'image': 1,
      'is_property': true,
      'readable': true,
      'code': 'A1',
      'title': 'Căn 1',
      'transaction_type': 'Sale',
      'property_type': 'Apartment',
      'price_vnd': 5200000000,
      'area_m2': 70,
      'bedrooms': 2,
      'location': 'Quận 7',
      'legal': 'Sổ hồng',
    },
  ],
  'comparison': comparison,
  'sources': <dynamic>[],
  'related': <dynamic>[],
  'clarify': clarify,
  'pending_actions': <dynamic>[],
};

void main() {
  setUpAll(() => registerFallbackValue(CancelToken()));

  testWidgets(
    'sheet hides camera, picks into tray, then sends exact photos/text',
    (WidgetTester tester) async {
      final _PhotoService service = _PhotoService();
      when(
        () => service.sendPhotos(
          any(),
          message: any(named: 'message'),
          sessionId: any(named: 'sessionId'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer((_) async => _answer());
      final _PhotoPicker picker = _PhotoPicker(<Uint8List>[
        Uint8List.fromList(<int>[1]),
      ], cameraAvailable: false);
      final ChatController chat = _controller(service, picker);
      addTearDown(chat.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ChatComposer(controller: chat)),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Gửi ảnh bất động sản'));
      await tester.pumpAndSettle();
      expect(find.text('Chụp ảnh'), findsNothing);
      await tester.tap(find.text('Chọn từ thư viện'));
      await tester.pumpAndSettle();
      expect(chat.photos, hasLength(1));
      await tester.enterText(find.byType(TextField), 'Mô tả ảnh');
      await tester.tap(find.bySemanticsLabel('Gửi tin nhắn'));
      await tester.pump();
      verify(
        () => service.sendPhotos(
          any(),
          message: 'Mô tả ảnh',
          sessionId: null,
          cancelToken: any(named: 'cancelToken'),
        ),
      ).called(1);
    },
  );

  testWidgets('three photos disable adding and empty text still sends', (
    WidgetTester tester,
  ) async {
    final _PhotoService service = _PhotoService();
    when(
      () => service.sendPhotos(
        any(),
        message: any(named: 'message'),
        sessionId: any(named: 'sessionId'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer((_) async => _answer());
    final ChatController chat = _controller(
      service,
      _PhotoPicker(
        List<Uint8List>.generate(3, (int i) => Uint8List.fromList(<int>[i])),
      ),
    );
    addTearDown(chat.dispose);
    await chat.addFromGallery();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ChatComposer(controller: chat)),
      ),
    );
    expect(find.bySemanticsLabel('Gửi ảnh bất động sản'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Gửi tin nhắn'));
    await tester.pump();
    verify(
      () => service.sendPhotos(
        any(),
        message: '',
        sessionId: null,
        cancelToken: any(named: 'cancelToken'),
      ),
    ).called(1);
  });

  testWidgets(
    'bad photo and over-limit text keep the composer text and block Enter',
    (WidgetTester tester) async {
      final _PhotoService service = _PhotoService();
      when(
        () => service.sendPhotos(
          any(),
          message: any(named: 'message'),
          sessionId: any(named: 'sessionId'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenThrow(
        const ApiException(
          kind: ApiFailureKind.validation,
          status: 400,
          code: 'INVALID_FILE',
          message: 'Ảnh 1 không hợp lệ.',
        ),
      );
      final ChatController chat = _controller(
        service,
        _PhotoPicker(<Uint8List>[
          Uint8List.fromList(<int>[1]),
        ]),
      );
      addTearDown(chat.dispose);
      await chat.addFromGallery();
      await chat.sendPhotos('Giữ lại');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ChatComposer(controller: chat)),
        ),
      );
      expect(chat.badPhoto, 1);
      await tester.enterText(find.byType(TextField), 'Giữ lại');
      await tester.tap(find.bySemanticsLabel('Gửi tin nhắn'));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(find.text('Giữ lại'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        List<String>.filled(1001, 'a').join(),
      );
      await tester.pump();
      expect(find.text('Tin nhắn kèm ảnh tối đa 1.000 ký tự.'), findsOneWidget);
      expect(find.textContaining('1001/1000'), findsOneWidget);
    },
  );

  testWidgets('waiting, history placeholders, and viewer close are exposed', (
    WidgetTester tester,
  ) async {
    final ChatPhoto photo = ChatPhoto(
      bytes: Uint8List.fromList(<int>[1]),
      filename: 'photo.jpg',
      contentType: 'image/jpeg',
    );
    final ChatMessage history = ChatMessage(
      id: 'history',
      role: ChatRole.user,
      text: '',
      rawText: '[Ảnh 1: gone]\n[Ảnh 2: gone]',
      photos: const <ChatPhoto>[],
      status: ChatStatus.done,
      createdAt: DateTime.utc(2026),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ChatPhotoMessageView(message: history)),
      ),
    );
    expect(find.bySemanticsLabel('Ảnh 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Ảnh 2'), findsOneWidget);

    final ChatMessage local = history.copyWith(
      rawText: null,
      photos: <ChatPhoto>[photo],
      text: '',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ChatPhotoMessageView(message: local)),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Mở ảnh 1'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Đóng ảnh'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Đóng ảnh'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Đóng ảnh'), findsNothing);
  });

  testWidgets('waiting text counts photos while the real request is pending', (
    WidgetTester tester,
  ) async {
    final _PhotoService service = _PhotoService();
    final Completer<Map<String, dynamic>> pending =
        Completer<Map<String, dynamic>>();
    when(
      () => service.sendPhotos(
        any(),
        message: any(named: 'message'),
        sessionId: any(named: 'sessionId'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer((_) => pending.future);
    final ChatController chat = _controller(
      service,
      _PhotoPicker(<Uint8List>[
        Uint8List.fromList(<int>[1]),
      ]),
    );
    addTearDown(chat.dispose);
    await chat.addFromGallery();
    final Future<void> request = chat.sendPhotos('Ảnh');
    final ChatMessage waiting = chat.messages.last;
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: chat,
        child: MaterialApp(
          home: Scaffold(body: ChatMessageView(message: waiting)),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Đang đọc 1 ảnh…'), findsOneWidget);
    pending.complete(_answer());
    await request;
  });

  testWidgets(
    'comparison values, number highlights, missing origins, rent, and no overflow',
    (WidgetTester tester) async {
      final PhotoComparison comparison = PhotoComparison(
        columns: <PhotoColumn>[
          const PhotoColumn(
            number: 1,
            images: <int>[1],
            origin: 'image',
            price: 850000,
            area: 70.5,
            pricePerM2: 74300000,
            bedrooms: 2,
          ),
          const PhotoColumn(
            number: 3,
            images: <int>[3],
            origin: 'terava',
            transactionType: 'rent',
            price: 15000000,
            pricePerM2: null,
            location: 'Quận 7',
          ),
        ],
        highlights: <PhotoHighlight>[
          const PhotoHighlight(kind: 'lowest_price', number: 1),
          const PhotoHighlight(kind: 'most_bedrooms', number: 3),
        ],
      );
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: MaterialApp(
            home: Scaffold(
              body: PhotoComparisonView(
                comparison: comparison,
                photos: const <ChatPhoto>[],
                sources: const <ChatSource>[],
              ),
            ),
          ),
        ),
      );
      expect(find.text('850.000 ₫'), findsOneWidget);
      expect(find.text('70,5 m²'), findsOneWidget);
      expect(find.text('74,3 tr/m²'), findsOneWidget);
      expect(find.text('15 triệu/tháng'), findsOneWidget);
      expect(find.text('Không thấy trong ảnh'), findsWidgets);
      expect(find.text('Chưa có dữ liệu'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
