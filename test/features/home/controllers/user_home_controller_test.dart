import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/features/home/controllers/user_home_controller.dart';
import 'package:pose_mobile/features/property/models/home_feed.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';

class _RecordingPropertyService extends PropertyService {
  _RecordingPropertyService(this.handler)
    : super(ApiClient(Dio(), const AppConfig()));

  final Future<HomeFeed> Function(void Function()? onWaking) handler;
  int calls = 0;

  @override
  Future<HomeFeed> home({void Function()? onWaking}) {
    calls++;
    return handler(onWaking);
  }
}

HomeFeed feed({int total = 532}) {
  return HomeFeed.fromJson(<String, dynamic>{
    'total': total,
    'types': <dynamic>[
      <String, dynamic>{'type': 'Apartment', 'total': 183},
    ],
    'projects': <dynamic>[],
    'latest': <dynamic>[],
    'rent': <dynamic>[],
  });
}

void main() {
  test(
    'loads the home feed once and ignores a duplicate initial load',
    () async {
      final _RecordingPropertyService service = _RecordingPropertyService(
        (_) async => feed(),
      );
      final UserHomeController controller = UserHomeController(service);
      addTearDown(controller.dispose);

      await controller.load();
      await controller.load();

      expect(service.calls, 1);
      expect(controller.status, UserHomeStatus.loaded);
      expect(controller.feed?.total, 532);
      expect(controller.feed?.types.single.total, 183);
    },
  );

  test(
    'reports waking, preserves old data on refresh failure, and retries',
    () async {
      int attempt = 0;
      final _RecordingPropertyService service = _RecordingPropertyService((
        onWaking,
      ) async {
        attempt++;
        if (attempt == 1) {
          return feed();
        }
        if (attempt == 2) {
          onWaking?.call();
          throw const ApiException(
            kind: ApiFailureKind.unavailable,
            message: 'Máy chủ đang khởi động.',
          );
        }
        return feed(total: 600);
      });
      final UserHomeController controller = UserHomeController(service);
      addTearDown(controller.dispose);

      await controller.load();
      await controller.refresh();

      expect(controller.isWaking, isFalse);
      expect(controller.feed?.total, 532);
      expect(controller.refreshError, 'Máy chủ đang khởi động.');

      await controller.retry();

      expect(controller.feed?.total, 600);
      expect(controller.refreshError, isNull);
      expect(controller.isRefreshing, isFalse);
    },
  );

  test('does not apply a response after the controller is disposed', () async {
    final Completer<HomeFeed> pending = Completer<HomeFeed>();
    final _RecordingPropertyService service = _RecordingPropertyService(
      (_) => pending.future,
    );
    final UserHomeController controller = UserHomeController(service);
    final Future<void> request = controller.load();

    controller.dispose();
    pending.complete(feed());
    await request;

    expect(controller.feed, isNull);
    expect(service.calls, 1);
  });
}
