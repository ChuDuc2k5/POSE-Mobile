import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/network/api_exception.dart';

import '../../support/test_doubles.dart';

void main() {
  test(
    'sends multipart fields and content type with 60 second timeouts',
    () async {
      final List<RequestOptions> requests = <RequestOptions>[];
      final Dio dio = Dio()
        ..options.headers['Content-Type'] = 'application/json'
        ..httpClientAdapter = FakeHttpAdapter((options) async {
          requests.add(options);
          return jsonResponse(<String, String>{'ok': 'yes'});
        });

      await ApiClient(dio, const AppConfig()).upload(
        '/upload',
        fields: <String, String>{'kind': 'avatar'},
        fileField: 'file',
        bytes: <int>[1, 2, 3],
        filename: 'a.png',
        contentType: 'image/png',
      );

      final RequestOptions request = requests.single;
      expect(
        request.contentType,
        startsWith('${Headers.multipartFormDataContentType}; boundary='),
      );
      expect(request.headers['Content-Type'], isNot('application/json'));
      expect(request.sendTimeout, const Duration(seconds: 60));
      expect(request.receiveTimeout, const Duration(seconds: 60));
      final FormData form = request.data as FormData;
      expect(
        form.fields.any(
          (MapEntry<String, String> field) =>
              field.key == 'kind' && field.value == 'avatar',
        ),
        isTrue,
      );
      expect(form.files.single.key, 'file');
      expect(form.files.single.value.filename, 'a.png');
    },
  );

  test('rebuilds FormData for a 401 retry', () async {
    final FakeTokenProvider provider = FakeTokenProvider();
    final List<RequestOptions> requests = <RequestOptions>[];
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        requests.add(options);
        if (requests.length == 1) {
          return jsonResponse(<String, String>{
            'message': 'expired',
          }, statusCode: 401);
        }
        return jsonResponse(<String, String>{'ok': 'yes'});
      });

    await ApiClient(dio, const AppConfig(), tokenProvider: provider).upload(
      '/upload',
      fields: <String, String>{'kind': 'avatar'},
      fileField: 'file',
      bytes: <int>[1, 2, 3],
      filename: 'a.png',
      contentType: 'image/png',
    );

    expect(requests, hasLength(2));
    expect(identical(requests[0].data, requests[1].data), isFalse);
    expect(requests[1].headers['Authorization'], 'Bearer new-token');
  });

  test('sends a real multipart boundary, field, and file bytes', () async {
    final HttpServer server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    addTearDown(() => server.close(force: true));
    final Future<({String? contentType, List<int> body})> received = server
        .first
        .then((request) async {
          final List<int> body = await request.fold<List<int>>(
            <int>[],
            (buffer, chunk) => buffer..addAll(chunk),
          );
          final String? contentType = request.headers.value(
            HttpHeaders.contentTypeHeader,
          );
          request.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write('{"ok":"yes"}');
          await request.response.close();
          return (contentType: contentType, body: body);
        });
    final ApiClient client = ApiClient(Dio(), const AppConfig());
    client.dio.options.baseUrl = 'http://${server.address.host}:${server.port}';
    await client.upload(
      '/upload',
      fields: <String, String>{'kind': 'avatar'},
      fileField: 'file',
      bytes: <int>[1, 2, 3],
      filename: 'a.png',
      contentType: 'image/png',
    );
    final ({String? contentType, List<int> body}) request = await received;
    expect(request.contentType, startsWith('multipart/form-data; boundary='));
    expect(String.fromCharCodes(request.body), contains('kind'));
    expect(request.body, containsAllInOrder(<int>[1, 2, 3]));
  });

  test(
    'uploads repeated image fields with a 90 second photo send timeout',
    () async {
      final List<RequestOptions> requests = <RequestOptions>[];
      final Dio dio = Dio()
        ..httpClientAdapter = FakeHttpAdapter((options) async {
          requests.add(options);
          return jsonResponse(<String, String>{'ok': 'yes'});
        });
      await ApiClient(dio, const AppConfig()).uploadFiles(
        '/ai/chat/images',
        fields: <String, String>{'mode': 'auto', 'store_transcript': 'true'},
        fileField: 'images',
        files: <ApiUploadFile>[
          ApiUploadFile(
            bytes: <int>[1],
            filename: 'anh-1.jpg',
            contentType: 'image/jpeg',
          ),
          ApiUploadFile(
            bytes: <int>[2],
            filename: 'anh-2.jpg',
            contentType: 'image/jpeg',
          ),
        ],
        receiveTimeout: const Duration(seconds: 90),
      );

      final RequestOptions request = requests.single;
      expect(request.sendTimeout, const Duration(seconds: 90));
      expect(request.receiveTimeout, const Duration(seconds: 90));
      final FormData form = request.data as FormData;
      expect(
        form.fields.map((MapEntry<String, String> field) => field.key),
        <String>['mode', 'store_transcript'],
      );
      expect(
        form.files.map((MapEntry<String, MultipartFile> file) => file.key),
        <String>['images', 'images'],
      );
      expect(
        form.files.map(
          (MapEntry<String, MultipartFile> file) => file.value.filename,
        ),
        <String>['anh-1.jpg', 'anh-2.jpg'],
      );
    },
  );

  test('maps a plain text 413 to the photo size notice', () async {
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter(
        (_) async => textResponse('proxy rejected', statusCode: 413),
      );
    await expectLater(
      ApiClient(dio, const AppConfig()).uploadFiles(
        '/ai/chat/images',
        fields: <String, String>{'mode': 'auto'},
        fileField: 'images',
        files: <ApiUploadFile>[
          ApiUploadFile(
            bytes: <int>[1],
            filename: 'anh-1.jpg',
            contentType: 'image/jpeg',
          ),
        ],
      ),
      throwsA(
        isA<ApiException>().having(
          (ApiException error) => error.message,
          'message',
          'Ảnh quá lớn. Bạn thử gửi ít ảnh hơn.',
        ),
      ),
    );
  });
}
