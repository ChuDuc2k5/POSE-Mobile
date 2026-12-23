import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/account/services/account_service.dart';

import '../../support/test_doubles.dart';

void main() {
  test('uploadAvatar sends only file and version multipart fields', () async {
    late RequestOptions request;
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        request = options;
        return jsonResponse(<String, dynamic>{
          'message': 'Đã cập nhật ảnh.',
          'profile': <String, dynamic>{
            'name': 'Minh Anh',
            'phone': '',
            'phoneVerified': false,
            'notificationsEnabled': true,
            'version': 2,
          },
        });
      });
    final AccountService service = AccountService(
      ApiClient(dio, const AppConfig()),
    );

    await service.uploadAvatar(
      bytes: Uint8List.fromList(<int>[1, 2, 3]),
      version: 7,
      filename: 'avatar.png',
      contentType: 'image/png',
    );

    expect(request.path, '/account/avatar');
    final FormData form = request.data as FormData;
    expect(
      form.fields.any((field) => field.key == 'version' && field.value == '7'),
      isTrue,
    );
    expect(form.files, hasLength(1));
    expect(form.files.single.key, 'file');
    expect(form.files.single.value.filename, 'avatar.png');
    expect(form.files.single.value.contentType?.mimeType, 'image/png');
  });

  test('profile uses the fixed profile endpoint', () async {
    late RequestOptions request;
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        request = options;
        return jsonResponse(<String, dynamic>{
          'profile': <String, dynamic>{
            'name': 'Minh Anh',
            'phone': '',
            'phoneVerified': false,
            'notificationsEnabled': true,
            'version': 4,
          },
          'history': <dynamic>[],
        });
      });
    final AccountService service = AccountService(
      ApiClient(dio, const AppConfig()),
    );

    final result = await service.profile();

    expect(request.path, '/account/profile');
    expect(request.method, 'GET');
    expect(result.profile.version, 4);
  });

  test('updateProfile includes all four fixed fields', () async {
    late RequestOptions request;
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        request = options;
        return jsonResponse(<String, dynamic>{
          'message': 'ok',
          'profile': <String, dynamic>{
            'name': 'Minh Anh',
            'phone': '+84123456789',
            'phoneVerified': false,
            'notificationsEnabled': false,
            'version': 5,
          },
        });
      });
    final AccountService service = AccountService(
      ApiClient(dio, const AppConfig()),
    );

    await service.updateProfile(
      name: 'Minh Anh',
      phone: '+84123456789',
      notificationsEnabled: false,
      version: 4,
    );

    expect(request.path, '/account/profile');
    expect(request.method, 'PATCH');
    expect(request.data, <String, dynamic>{
      'name': 'Minh Anh',
      'phone': '+84123456789',
      'notificationsEnabled': false,
      'version': 4,
    });
  });

  test('sendPhoneCode posts without a body', () async {
    late RequestOptions request;
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        request = options;
        return jsonResponse(<String, String>{'message': 'sent'});
      });
    final String message = await AccountService(
      ApiClient(dio, const AppConfig()),
    ).sendPhoneCode();
    expect(request.path, '/account/phone/send');
    expect(request.data, isNull);
    expect(message, 'sent');
  });

  test('verifyPhone sends the token field', () async {
    late RequestOptions request;
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        request = options;
        return jsonResponse(<String, dynamic>{
          'message': 'verified',
          'profile': <String, dynamic>{
            'name': 'Minh Anh',
            'phone': '+84123456789',
            'phoneVerified': true,
            'notificationsEnabled': true,
            'version': 2,
          },
        });
      });
    final result = await AccountService(ApiClient(dio, const AppConfig()))
        .verifyPhone('123456');
    expect(request.path, '/account/phone/verify');
    expect(request.data, <String, String>{'token': '123456'});
    expect(result.profile.phoneVerified, isTrue);
  });

  test('contactConsents reads the fixed endpoint', () async {
    late RequestOptions request;
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        request = options;
        return jsonResponse(<String, dynamic>{
          'phone_verified': true,
          'purposes': <dynamic>[],
          'history': <dynamic>[],
        });
      });
    final result = await AccountService(ApiClient(dio, const AppConfig()))
        .contactConsents();
    expect(request.path, '/account/contact-consents');
    expect(result.phoneVerified, isTrue);
  });

  test('setContactConsent sends purpose and granted', () async {
    late RequestOptions request;
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        request = options;
        return jsonResponse(<String, dynamic>{
          'phone_verified': false,
          'purposes': <dynamic>[],
        });
      });
    await AccountService(ApiClient(dio, const AppConfig()))
        .setContactConsent('Call', true);
    expect(request.path, '/account/contact-consents');
    expect(request.data, <String, dynamic>{'purpose': 'Call', 'granted': true});
  });

  test('behaviorEnabled reads enabled', () async {
    late RequestOptions request;
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        request = options;
        return jsonResponse(<String, bool>{'enabled': true});
      });
    final bool enabled = await AccountService(ApiClient(dio, const AppConfig()))
        .behaviorEnabled();
    expect(request.path, '/account/lead-behavior');
    expect(enabled, isTrue);
  });

  test('setBehavior sends enabled', () async {
    late RequestOptions request;
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        request = options;
        return jsonResponse(<String, bool>{'enabled': false});
      });
    final bool enabled = await AccountService(ApiClient(dio, const AppConfig()))
        .setBehavior(false);
    expect(request.path, '/account/lead-behavior');
    expect(request.data, <String, bool>{'enabled': false});
    expect(enabled, isFalse);
  });

  test('marketingEmail parses the complete response', () async {
    late RequestOptions request;
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        request = options;
        return jsonResponse(<String, dynamic>{
          'enabled': true,
          'behavior_enabled': false,
          'email': 'user@example.com',
        });
      });
    final result = await AccountService(ApiClient(dio, const AppConfig()))
        .marketingEmail();
    expect(request.path, '/account/marketing-email');
    expect(result.email, 'user@example.com');
    expect(result.enabled, isTrue);
  });
}
