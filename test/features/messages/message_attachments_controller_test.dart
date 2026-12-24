import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/assistant/services/photo_picker.dart';
import 'package:pose_mobile/features/messages/controllers/message_attachments_controller.dart';
import 'package:pose_mobile/features/messages/services/messages_service.dart';

import '../../support/app_harness.dart';

class FakePhotoPicker implements PhotoPicker {
  Object? failure;
  List<Uint8List> images = <Uint8List>[];
  @override
  bool get hasCamera => false;
  @override
  Future<Uint8List?> camera() async => null;
  @override
  Future<List<Uint8List>> gallery(int limit) async {
    if (failure != null) throw failure!;
    return images;
  }

  @override
  Future<List<Uint8List>> retrieveLostData() async => <Uint8List>[];
}

void main() {
  test('saved home loader reads RPC rows and keeps empty state', () async {
    bool empty = false;
    final AppHarness harness = AppHarness(
      handler: (options) async => jsonResponse(<String, dynamic>{
        'items': empty
            ? <dynamic>[]
            : <dynamic>[
                <String, dynamic>{
                  'property_id': 'p1',
                  'property': <String, dynamic>{'name': 'The Aurora'},
                },
              ],
        'total': empty ? 0 : 1,
      }),
    );
    final MessageAttachmentsController controller =
        MessageAttachmentsController(
          MessagesService(harness.client),
          picker: FakePhotoPicker(),
        );
    await controller.loadHomes();
    expect(controller.homes.single.name, 'The Aurora');
    expect(harness.adapter.requests.single.path, '/customer/favorites');
    empty = true;
    await controller.loadHomes();
    expect(controller.homes, isEmpty);
    expect(controller.error, isNull);
    controller.dispose();
    harness.dispose();
  });

  test('denied and unreadable photos show clear errors', () async {
    final AppHarness harness = AppHarness();
    final FakePhotoPicker picker = FakePhotoPicker()
      ..failure = const PhotoException(PhotoExceptionKind.denied);
    final MessageAttachmentsController controller =
        MessageAttachmentsController(
          MessagesService(harness.client),
          picker: picker,
        );
    expect(await controller.gallery(), isEmpty);
    expect(controller.error, 'Bạn chưa cấp quyền truy cập ảnh hoặc camera.');
    picker.failure = null;
    picker.images = <Uint8List>[
      Uint8List.fromList(<int>[1, 2, 3]),
    ];
    controller.clearError();
    expect(await controller.gallery(), isEmpty);
    expect(controller.error, 'Không thể đọc ảnh này.');
    controller.dispose();
    harness.dispose();
  });
}
