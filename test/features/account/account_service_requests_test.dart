import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/account/models/profile.dart';
import 'package:pose_mobile/features/account/services/account_service.dart';

import '../../support/test_doubles.dart';

Map<String, dynamic> _profileJson({int version = 1}) => <String, dynamic>{
  'profile': <String, dynamic>{
    'name': 'Minh Anh',
    'phone': '+84 909 123 456',
    'phoneVerified': true,
    'notificationsEnabled': true,
    'version': version,
  },
  'message': 'Đã lưu.',
};

void main() {
  late FakeHttpAdapter adapter;
  late AccountService service;

  setUp(() {
    adapter = FakeHttpAdapter((_) async => jsonResponse(_profileJson()));
    final Dio dio = Dio()..httpClientAdapter = adapter;
    service = AccountService(ApiClient(dio, const AppConfig()));
  });

  test(
    'profile requests the account profile and parses the response',
    () async {
      final ProfileResult result = await service.profile();
      expect(adapter.requests.single.path, '/account/profile');
      expect(result.profile.name, 'Minh Anh');
      expect(result.message, 'Đã lưu.');
    },
  );

  test('updateProfile sends the exact four-field body', () async {
    await service.updateProfile(
      name: ' Tên mới ',
      phone: '+84 909 123 456',
      notificationsEnabled: false,
      version: 7,
    );
    final RequestOptions request = adapter.requests.single;
    expect(request.path, '/account/profile');
    expect(request.method, 'PATCH');
    expect(request.data, <String, dynamic>{
      'name': ' Tên mới ',
      'phone': '+84 909 123 456',
      'notificationsEnabled': false,
      'version': 7,
    });
  });

  test('uploadAvatar sends version, file name, and PNG content type', () async {
    await service.uploadAvatar(
      bytes: Uint8List.fromList(<int>[1, 2, 3]),
      version: 5,
      filename: 'avatar.png',
      contentType: 'image/png',
    );
    final FormData form = adapter.requests.single.data as FormData;
    expect(form.fields, hasLength(1));
    expect(form.fields.single.key, 'version');
    expect(form.fields.single.value, '5');
    expect(form.files.single.key, 'file');
    expect(form.files.single.value.filename, 'avatar.png');
    expect(form.files.single.value.contentType?.mimeType, 'image/png');
  });

  test('sendPhoneCode posts without a request body', () async {
    adapter = FakeHttpAdapter(
      (_) async => jsonResponse(<String, String>{'message': 'Đã gửi.'}),
    );
    service = AccountService(
      ApiClient(Dio()..httpClientAdapter = adapter, const AppConfig()),
    );
    expect(await service.sendPhoneCode(), 'Đã gửi.');
    expect(adapter.requests.single.path, '/account/phone/send');
    expect(adapter.requests.single.data, isNull);
  });

  test('verifyPhone sends the token field and updates the profile', () async {
    adapter = FakeHttpAdapter(
      (_) async => jsonResponse(<String, dynamic>{
        ..._profileJson(),
        'message': 'Đã xác minh.',
      }),
    );
    service = AccountService(
      ApiClient(Dio()..httpClientAdapter = adapter, const AppConfig()),
    );
    final PhoneVerified result = await service.verifyPhone('123456');
    expect(adapter.requests.single.data, <String, String>{'token': '123456'});
    expect(result.profile.phoneVerified, isTrue);
    expect(result.message, 'Đã xác minh.');
  });

  test('contactConsents parses phone status, purposes, and history', () async {
    adapter = FakeHttpAdapter(
      (_) async => jsonResponse(<String, dynamic>{
        'phone_verified': true,
        'purposes': <Map<String, dynamic>>[
          <String, dynamic>{'purpose': 'Call', 'granted': true},
        ],
        'history': <String>['Call'],
      }),
    );
    service = AccountService(
      ApiClient(Dio()..httpClientAdapter = adapter, const AppConfig()),
    );
    final ContactConsents result = await service.contactConsents();
    expect(result.phoneVerified, isTrue);
    expect(result.purposes.single.purpose, 'Call');
    expect(result.history, <String>['Call']);
  });

  test('setContactConsent sends purpose and granted', () async {
    adapter = FakeHttpAdapter(
      (_) async => jsonResponse(<String, dynamic>{
        'phone_verified': true,
        'purposes': <Map<String, dynamic>>[
          <String, dynamic>{'purpose': 'Recording', 'granted': false},
        ],
      }),
    );
    service = AccountService(
      ApiClient(Dio()..httpClientAdapter = adapter, const AppConfig()),
    );
    final ContactConsents result = await service.setContactConsent(
      'Recording',
      false,
    );
    expect(adapter.requests.single.data, <String, dynamic>{
      'purpose': 'Recording',
      'granted': false,
    });
    expect(result.purposes.single.granted, isFalse);
  });

  test('behavior and marketing methods use their exact endpoints', () async {
    int requestNumber = 0;
    adapter = FakeHttpAdapter((options) async {
      requestNumber++;
      if (options.path.endsWith('lead-behavior')) {
        return jsonResponse(<String, dynamic>{'enabled': requestNumber == 1});
      }
      return jsonResponse(<String, dynamic>{
        'enabled': true,
        'behavior_enabled': true,
        'email': 'user@example.com',
      });
    });
    service = AccountService(
      ApiClient(Dio()..httpClientAdapter = adapter, const AppConfig()),
    );
    expect(await service.behaviorEnabled(), isTrue);
    expect(await service.setBehavior(false), isFalse);
    final MarketingEmail marketing = await service.marketingEmail();
    expect(marketing.email, 'user@example.com');
    await service.setMarketingEmail(true);
    expect(adapter.requests.map((RequestOptions value) => value.path), <String>[
      '/account/lead-behavior',
      '/account/lead-behavior',
      '/account/marketing-email',
      '/account/marketing-email',
    ]);
  });
}
