import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/account/controllers/privacy_controller.dart';
import 'package:pose_mobile/features/account/services/account_service.dart';

import '../../support/app_harness.dart';

Future<ResponseBody> _privacyResponse(RequestOptions options) async {
  switch (options.path) {
    case '/account/contact-consents':
      return jsonResponse(<String, dynamic>{
        'phone_verified': true,
        'purposes': <Map<String, dynamic>>[
          <String, dynamic>{'purpose': 'Call', 'granted': false},
        ],
      });
    case '/account/lead-behavior':
      return jsonResponse(<String, dynamic>{'enabled': true});
    case '/account/marketing-email':
      return jsonResponse(<String, dynamic>{
        'enabled': false,
        'behavior_enabled': true,
        'email': 'minh@example.com',
      });
    default:
      return jsonResponse(<String, dynamic>{'message': 'ok'});
  }
}

PrivacyController _controller(AppHarness harness) {
  return PrivacyController(AccountService(harness.client));
}

void main() {
  test('privacy loads the three sections in parallel', () async {
    final AppHarness harness = AppHarness(handler: _privacyResponse);
    final PrivacyController controller = _controller(harness);
    await controller.load();
    expect(controller.consents?.phoneVerified, isTrue);
    expect(controller.behavior, isTrue);
    expect(controller.marketing?.email, 'minh@example.com');
    expect(
      harness.adapter.requests.map((RequestOptions request) => request.path),
      containsAll(<String>[
        '/account/contact-consents',
        '/account/lead-behavior',
        '/account/marketing-email',
      ]),
    );
    harness.dispose();
  });

  test('sales privacy loads only the Call consent', () async {
    final AppHarness harness = AppHarness(handler: _privacyResponse);
    final PrivacyController controller = PrivacyController(
      AccountService(harness.client),
      user: false,
    );
    await controller.load();
    expect(controller.consents, isNotNull);
    expect(controller.behavior, isNull);
    expect(controller.marketing, isNull);
    expect(
      harness.adapter.requests.map((RequestOptions request) => request.path),
      <String>['/account/contact-consents'],
    );
    harness.dispose();
  });

  test('privacy keeps section errors independent', () async {
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.path == '/account/lead-behavior') {
          return jsonResponse(<String, String>{
            'message': 'Không có quyền.',
          }, statusCode: 403);
        }
        return _privacyResponse(options);
      },
    );
    final PrivacyController controller = _controller(harness);
    await controller.load();
    expect(controller.behaviorError, 'Không có quyền.');
    expect(controller.contactError, isNull);
    expect(controller.marketingError, isNull);
    harness.dispose();
  });

  test('call stays off and sends nothing for an unverified phone', () async {
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.path == '/account/contact-consents') {
          return jsonResponse(<String, dynamic>{
            'phone_verified': false,
            'purposes': <Map<String, dynamic>>[
              <String, dynamic>{'purpose': 'Call', 'granted': true},
            ],
          });
        }
        return _privacyResponse(options);
      },
    );
    final PrivacyController controller = _controller(harness);
    await controller.load();
    await controller.setCall(true);
    expect(controller.callGranted, isFalse);
    expect(
      harness.adapter.requests.where(
        (RequestOptions request) => request.path == '/account/contact-consents',
      ),
      hasLength(1),
    );
    harness.dispose();
  });

  test('call consent sends the exact purpose and body', () async {
    final AppHarness harness = AppHarness(handler: _privacyResponse);
    final PrivacyController controller = _controller(harness);
    await controller.load();
    await controller.setCall(true);
    final RequestOptions request = harness.adapter.requests.last;
    expect(request.path, '/account/contact-consents');
    expect(request.data, <String, dynamic>{'purpose': 'Call', 'granted': true});
    expect(controller.callGranted, isTrue);
    harness.dispose();
  });

  test(
    'failed call consent rolls back and exposes the server message',
    () async {
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) async {
          if (options.method == 'POST') {
            return jsonResponse(<String, String>{
              'message': 'Không thể lưu.',
            }, statusCode: 500);
          }
          return _privacyResponse(options);
        },
      );
      final PrivacyController controller = _controller(harness);
      await controller.load();
      await controller.setCall(true);
      expect(controller.callGranted, isFalse);
      expect(controller.takeMessage(), 'Không thể lưu.');
      harness.dispose();
    },
  );

  test(
    'turning behavior off also turns email off without an email request',
    () async {
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) async {
          if (options.path == '/account/marketing-email') {
            return jsonResponse(<String, dynamic>{
              'enabled': true,
              'behavior_enabled': true,
              'email': 'minh@example.com',
            });
          }
          if (options.path == '/account/lead-behavior' &&
              options.method == 'PUT') {
            return jsonResponse(<String, dynamic>{'enabled': false});
          }
          return _privacyResponse(options);
        },
      );
      final PrivacyController controller = _controller(harness);
      await controller.load();
      await controller.setBehavior(false);
      expect(controller.behavior, isFalse);
      expect(controller.marketing?.enabled, isFalse);
      expect(
        harness.adapter.requests.where(
          (RequestOptions request) =>
              request.path == '/account/marketing-email' &&
              request.method == 'PUT',
        ),
        isEmpty,
      );
      harness.dispose();
    },
  );

  test(
    'enabling email first enables behavior and sends both bodies in order',
    () async {
      final List<String> order = <String>[];
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) async {
          if (options.method == 'PUT') order.add(options.path);
          if (options.path == '/account/lead-behavior' &&
              options.method == 'GET') {
            return jsonResponse(<String, dynamic>{'enabled': false});
          }
          if (options.path == '/account/lead-behavior' &&
              options.method == 'PUT') {
            return jsonResponse(<String, dynamic>{'enabled': true});
          }
          if (options.path == '/account/marketing-email') {
            return jsonResponse(<String, dynamic>{
              'enabled': true,
              'behavior_enabled': true,
              'email': 'minh@example.com',
            });
          }
          return _privacyResponse(options);
        },
      );
      final PrivacyController controller = _controller(harness);
      await controller.load();
      await controller.setMarketing(true);
      expect(order, <String>[
        '/account/lead-behavior',
        '/account/marketing-email',
      ]);
      final List<RequestOptions> puts = harness.adapter.requests
          .where((RequestOptions request) => request.method == 'PUT')
          .toList();
      expect(puts[0].data, <String, dynamic>{'enabled': true});
      expect(puts[1].data, <String, dynamic>{'enabled': true});
      harness.dispose();
    },
  );

  test('failed second email request keeps behavior on and email off', () async {
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.path == '/account/lead-behavior' &&
            options.method == 'PUT') {
          return jsonResponse(<String, dynamic>{'enabled': true});
        }
        if (options.path == '/account/marketing-email' &&
            options.method == 'PUT') {
          return jsonResponse(<String, String>{
            'message': 'Email bị từ chối.',
          }, statusCode: 403);
        }
        return _privacyResponse(options);
      },
    );
    final PrivacyController controller = _controller(harness);
    await controller.load();
    await controller.setBehavior(false);
    await controller.setMarketing(true);
    expect(controller.behavior, isTrue);
    expect(controller.marketing?.enabled, isFalse);
    expect(controller.takeMessage(), 'Email bị từ chối.');
    harness.dispose();
  });

  test('a saving toggle accepts only one request at a time', () async {
    final Completer<ResponseBody> pending = Completer<ResponseBody>();
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.path == '/account/marketing-email' &&
            options.method == 'PUT') {
          return pending.future;
        }
        return _privacyResponse(options);
      },
    );
    final PrivacyController controller = _controller(harness);
    await controller.load();
    final Future<void> first = controller.setMarketing(true);
    final Future<void> second = controller.setMarketing(true);
    for (int attempt = 0; attempt < 10; attempt++) {
      if (harness.adapter.requests.any(
        (RequestOptions request) =>
            request.path == '/account/marketing-email' &&
            request.method == 'PUT',
      )) {
        break;
      }
      await Future<void>.delayed(Duration.zero);
    }
    expect(
      harness.adapter.requests.where(
        (RequestOptions request) =>
            request.path == '/account/marketing-email' &&
            request.method == 'PUT',
      ),
      hasLength(1),
    );
    pending.complete(
      jsonResponse(<String, dynamic>{
        'enabled': true,
        'behavior_enabled': true,
        'email': 'minh@example.com',
      }),
    );
    await Future.wait(<Future<void>>[first, second]);
    harness.dispose();
  });
}
