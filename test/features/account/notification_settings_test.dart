import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:pose_mobile/features/account/controllers/notification_settings_controller.dart';
import 'package:pose_mobile/features/account/views/notification_settings_view.dart';
import 'package:pose_mobile/features/account/views/widgets/toggle_switch_row.dart';

import '../../support/app_harness.dart';

Map<String, dynamic> _profile({
  bool notificationsEnabled = true,
  int version = 7,
}) {
  return <String, dynamic>{
    'profile': <String, dynamic>{
      'name': 'Minh Anh',
      'phone': '+84912345678',
      'phoneVerified': true,
      'notificationsEnabled': notificationsEnabled,
      'version': version,
    },
  };
}

Future<ResponseBody> _profileResponse(RequestOptions options) async {
  return jsonResponse(_profile());
}

void main() {
  test('notifications loads the missing profile', () async {
    final AppHarness harness = AppHarness(handler: _profileResponse);
    final NotificationSettingsController controller =
        NotificationSettingsController(harness.dependencies.profile);
    await controller.load();
    expect(controller.loading, isFalse);
    expect(controller.enabled, isTrue);
    expect(
      harness.adapter.requests.map((RequestOptions request) => request.path),
      <String>['/account/profile'],
    );
    controller.dispose();
    harness.dispose();
  });

  test('notifications sends the exact partial profile body', () async {
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.method == 'PATCH') {
          return jsonResponse(_profile(notificationsEnabled: false));
        }
        return _profileResponse(options);
      },
    );
    final NotificationSettingsController controller =
        NotificationSettingsController(harness.dependencies.profile);
    await controller.load();
    await controller.setEnabled(false);
    final RequestOptions request = harness.adapter.requests.last;
    expect(request.method, 'PATCH');
    expect(request.path, '/account/profile');
    expect(request.data, <String, dynamic>{
      'name': 'Minh Anh',
      'phone': '+84912345678',
      'notificationsEnabled': false,
      'version': 7,
    });
    expect(controller.enabled, isFalse);
    controller.dispose();
    harness.dispose();
  });

  test(
    'notification conflict keeps the refreshed version for the retry',
    () async {
      int profileLoads = 0;
      int saves = 0;
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) async {
          if (options.method == 'PATCH') {
            saves++;
            if (saves == 1) {
              return jsonResponse(<String, String>{
                'message': 'Conflict',
              }, statusCode: 409);
            }
            return jsonResponse(
              _profile(notificationsEnabled: false, version: 8),
            );
          }
          profileLoads++;
          return jsonResponse(_profile(version: profileLoads == 1 ? 7 : 8));
        },
      );
      final NotificationSettingsController controller =
          NotificationSettingsController(harness.dependencies.profile);
      await controller.load();
      await controller.setEnabled(false);
      expect(controller.enabled, isTrue);
      await controller.setEnabled(false);
      expect(controller.enabled, isFalse);
      final RequestOptions retry = harness.adapter.requests.last;
      expect(retry.data, <String, dynamic>{
        'name': 'Minh Anh',
        'phone': '+84912345678',
        'notificationsEnabled': false,
        'version': 8,
      });
      controller.dispose();
      harness.dispose();
    },
  );

  test(
    'notifications roll back and show the server message on failure',
    () async {
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) async {
          if (options.method == 'PATCH') {
            return jsonResponse(<String, String>{
              'message': 'Không thể cập nhật.',
            }, statusCode: 500);
          }
          return _profileResponse(options);
        },
      );
      final NotificationSettingsController controller =
          NotificationSettingsController(harness.dependencies.profile);
      await controller.load();
      await controller.setEnabled(false);
      expect(controller.enabled, isTrue);
      expect(controller.error, 'Không thể cập nhật.');
      expect(controller.takeMessage(), 'Không thể cập nhật.');
      controller.dispose();
      harness.dispose();
    },
  );

  test('notification load exposes a retryable server error', () async {
    int calls = 0;
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        calls++;
        if (calls == 1) {
          return jsonResponse(<String, String>{
            'message': 'Tạm thời không tải được.',
          }, statusCode: 500);
        }
        return _profileResponse(options);
      },
    );
    final NotificationSettingsController controller =
        NotificationSettingsController(harness.dependencies.profile);
    await controller.load();
    expect(controller.error, 'Tạm thời không tải được.');
    await controller.retry();
    expect(controller.error, isNull);
    expect(controller.enabled, isTrue);
    controller.dispose();
    harness.dispose();
  });

  test(
    'notification save is not started twice while a request is pending',
    () async {
      final Completer<ResponseBody> pending = Completer<ResponseBody>();
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) async {
          if (options.method == 'PATCH') return pending.future;
          return _profileResponse(options);
        },
      );
      final NotificationSettingsController controller =
          NotificationSettingsController(harness.dependencies.profile);
      await controller.load();
      final Future<void> first = controller.setEnabled(false);
      await controller.setEnabled(true);
      expect(controller.saving, isTrue);
      for (int attempt = 0; attempt < 10; attempt++) {
        if (harness.adapter.requests.any(
          (RequestOptions request) => request.method == 'PATCH',
        )) {
          break;
        }
        await Future<void>.delayed(Duration.zero);
      }
      expect(
        harness.adapter.requests.where(
          (RequestOptions request) => request.method == 'PATCH',
        ),
        hasLength(1),
      );
      pending.complete(jsonResponse(_profile(notificationsEnabled: false)));
      await first;
      controller.dispose();
      harness.dispose();
    },
  );

  testWidgets('notification page shows a snackbar after a failed switch', (
    tester,
  ) async {
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.method == 'PATCH') {
          return jsonResponse(<String, String>{
            'message': 'Save error',
          }, statusCode: 500);
        }
        return _profileResponse(options);
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider.value(
          value: harness.dependencies.profile,
          child: const NotificationSettingsView(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ToggleSwitchRow));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text('Save error'),
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<ToggleSwitchRow>(find.byType(ToggleSwitchRow)).value,
      isTrue,
    );
    harness.dispose();
  });

  testWidgets('notifications fit at 320 px with 1.3 text scale', (
    tester,
  ) async {
    final AppHarness harness = AppHarness(handler: _profileResponse);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: SizedBox(
            width: 320,
            height: 640,
            child: ChangeNotifierProvider.value(
              value: harness.dependencies.profile,
              child: const NotificationSettingsView(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    harness.dispose();
  });
}
