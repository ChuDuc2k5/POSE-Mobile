import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';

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
}
