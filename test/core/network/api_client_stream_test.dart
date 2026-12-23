import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/core/network/server_event.dart';

import '../../support/test_doubles.dart';

void main() {
  test('returns parsed SSE events', () async {
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter(
        (_) async => ResponseBody.fromString(
          'event: answer\ndata: {"text":"Xin chào"}\n\n',
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['text/event-stream'],
          },
        ),
      );
    final ApiStream result = await ApiClient(
      dio,
      const AppConfig(),
    ).postStream('/assistant', body: <String, dynamic>{'text': 'hi'});

    expect((await result.events!.single).data['text'], 'Xin chào');
  });

  test('returns a plain JSON answer', () async {
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter(
        (_) async => jsonResponse(<String, String>{'answer': 'ok'}),
      );
    final ApiStream result = await ApiClient(
      dio,
      const AppConfig(),
    ).postStream('/assistant', body: <String, dynamic>{});

    expect(result.json, <String, String>{'answer': 'ok'});
    expect(result.events, isNull);
  });

  test('refreshes once and retries a stream request', () async {
    final FakeTokenProvider provider = FakeTokenProvider();
    var calls = 0;
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        calls++;
        if (calls == 1) {
          return jsonResponse(<String, String>{
            'message': 'expired',
          }, statusCode: 401);
        }
        return ResponseBody.fromString(
          'data: {"ok":true}\n\n',
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['text/event-stream'],
          },
        );
      });
    final ApiStream result = await ApiClient(
      dio,
      const AppConfig(),
      tokenProvider: provider,
    ).postStream('/assistant', body: <String, dynamic>{});

    expect((await result.events!.single).data['ok'], true);
    expect(calls, 2);
    expect(provider.refreshCalls, 1);
  });

  test('keeps a streamed JSON error message', () async {
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter(
        (_) async => jsonResponse(<String, String>{
          'message': 'Không thể xử lý',
        }, statusCode: 400),
      );

    await expectLater(
      ApiClient(
        dio,
        const AppConfig(),
      ).postStream('/assistant', body: <String, dynamic>{}),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'Không thể xử lý',
        ),
      ),
    );
  });

  test('keeps the code and message from a streamed JSON error', () async {
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter(
        (_) async => jsonResponse(<String, String>{
          'message': 'Phiên không còn hợp lệ',
          'code': 'SESSION_CONFLICT',
        }, statusCode: 409),
      );

    await expectLater(
      ApiClient(
        dio,
        const AppConfig(),
      ).postStream('/assistant', body: <String, dynamic>{}),
      throwsA(
        isA<ApiException>()
            .having((error) => error.status, 'status', 409)
            .having((error) => error.code, 'code', 'SESSION_CONFLICT')
            .having(
              (error) => error.message,
              'message',
              'Phiên không còn hợp lệ',
            ),
      ),
    );
  });

  test(
    'maps cancellation before the answer and while reading events',
    () async {
      final CancelToken token = CancelToken();
      token.cancel();
      final Dio dio = Dio()
        ..httpClientAdapter = FakeHttpAdapter((options) async {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.cancel,
          );
        });

      await expectLater(
        ApiClient(dio, const AppConfig()).postStream(
          '/assistant',
          body: <String, dynamic>{},
          cancelToken: token,
        ),
        throwsA(
          isA<ApiException>().having(
            (ApiException error) => error.kind,
            'kind',
            ApiFailureKind.cancelled,
          ),
        ),
      );

      final StreamController<Uint8List> controller =
          StreamController<Uint8List>();
      final Dio streamingDio = Dio()
        ..httpClientAdapter = FakeHttpAdapter(
          (_) async => ResponseBody(controller.stream, 200),
        );
      final ApiStream result = await ApiClient(
        streamingDio,
        const AppConfig(),
      ).postStream('/assistant', body: <String, dynamic>{});
      final Future<List<dynamic>> reading = result.events!.toList();
      controller.addError(
        DioException(
          requestOptions: RequestOptions(path: '/assistant'),
          type: DioExceptionType.cancel,
        ),
      );
      await expectLater(
        reading,
        throwsA(
          isA<ApiException>().having(
            (ApiException error) => error.kind,
            'kind',
            ApiFailureKind.cancelled,
          ),
        ),
      );
      await controller.close();
    },
  );
  test('cancelling during the 401 retry maps to cancelled', () async {
    final FakeTokenProvider provider = FakeTokenProvider();
    final CancelToken cancelToken = CancelToken();
    var calls = 0;
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        calls++;
        if (calls == 1) {
          return jsonResponse(<String, String>{
            'message': 'expired',
          }, statusCode: 401);
        }
        cancelToken.cancel();
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
        );
      });
    await expectLater(
      ApiClient(dio, const AppConfig(), tokenProvider: provider).postStream(
        '/assistant',
        body: <String, dynamic>{},
        cancelToken: cancelToken,
      ),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiFailureKind.cancelled,
        ),
      ),
    );
  });

  test('maps socket, HTTP, and receive timeout errors while reading as network failures', () async {
    for (final Object error in <Object>[
      SocketException('offline'),
      const HttpException('broken'),
      DioException(
        requestOptions: RequestOptions(path: '/assistant'),
        type: DioExceptionType.receiveTimeout,
      ),
    ]) {
      final StreamController<Uint8List> controller =
          StreamController<Uint8List>();
      final Dio dio = Dio()
        ..httpClientAdapter = FakeHttpAdapter(
          (_) async => ResponseBody(controller.stream, 200),
        );
      final ApiStream result = await ApiClient(
        dio,
        const AppConfig(),
      ).postStream('/assistant', body: <String, dynamic>{});
      final Future<List<ServerEvent>> reading = result.events!.toList();
      controller.addError(error);
      final Matcher matcher = error is DioException
          ? isA<ApiException>().having(
              (value) => value.timedOut,
              'timedOut',
              true,
            )
          : isA<ApiException>().having(
              (value) => value.kind,
              'kind',
              ApiFailureKind.network,
            );
      await expectLater(reading, throwsA(matcher));
      await controller.close();
    }
  });

  test('uses a fallback message for a non-JSON 502 body', () async {
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter(
        (_) async => textResponse('bad gateway', statusCode: 502),
      );
    await expectLater(
      ApiClient(
        dio,
        const AppConfig(),
      ).postStream('/assistant', body: <String, dynamic>{}),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          isNotEmpty,
        ),
      ),
    );
  });
}
