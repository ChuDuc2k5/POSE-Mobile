import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/network/api_exception.dart';

import '../../support/test_doubles.dart';

void main() {
  test(
    'five concurrent 401 responses share one refresh and retry with its token',
    () async {
      final FakeTokenProvider provider = FakeTokenProvider();
      provider.refreshCompleter = Completer<bool>();
      final FakeHttpAdapter adapter = FakeHttpAdapter((
        RequestOptions options,
      ) async {
        if (options.headers['Authorization'] == 'Bearer old-token') {
          return jsonResponse(<String, String>{
            'message': 'expired',
          }, statusCode: 401);
        }
        return jsonResponse(<String, String>{'ok': 'yes'});
      });
      final ApiClient client = makeClient(adapter, provider);
      final List<Future<Map<String, dynamic>>> requests =
          List<Future<Map<String, dynamic>>>.generate(
            5,
            (_) => client.get('/protected'),
          );

      for (
        int attempt = 0;
        attempt < 5 && provider.refreshCalls == 0;
        attempt++
      ) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(provider.refreshCalls, 1);
      provider.refreshCompleter!.complete(true);
      final List<Map<String, dynamic>> responses = await Future.wait(requests);

      expect(responses, hasLength(5));
      expect(provider.refreshCalls, 1);
      expect(adapter.requests, hasLength(10));
      expect(
        adapter.requests
            .skip(5)
            .every(
              (RequestOptions request) =>
                  request.headers['Authorization'] == 'Bearer new-token',
            ),
        isTrue,
      );
    },
  );

  test('a second 401 is not retried again', () async {
    final FakeTokenProvider provider = FakeTokenProvider();
    final FakeHttpAdapter adapter = FakeHttpAdapter(
      (_) async =>
          jsonResponse(<String, String>{'message': 'expired'}, statusCode: 401),
    );
    final ApiClient client = makeClient(adapter, provider);

    await expectLater(
      client.get('/protected'),
      throwsA(
        isA<ApiException>().having(
          (ApiException error) => error.status,
          'status',
          401,
        ),
      ),
    );
    expect(provider.refreshCalls, 1);
    expect(adapter.requests, hasLength(2));
  });

  test('failed refresh does not retry the request', () async {
    final FakeTokenProvider provider = FakeTokenProvider();
    provider.refreshCompleter = Completer<bool>();
    final FakeHttpAdapter adapter = FakeHttpAdapter(
      (_) async =>
          jsonResponse(<String, String>{'message': 'expired'}, statusCode: 401),
    );
    final ApiClient client = makeClient(adapter, provider);
    final Future<Map<String, dynamic>> request = client.get('/protected');
    for (
      int attempt = 0;
      attempt < 5 && provider.refreshCalls == 0;
      attempt++
    ) {
      await Future<void>.delayed(Duration.zero);
    }
    provider.refreshCompleter!.complete(false);

    await expectLater(request, throwsA(isA<ApiException>()));
    expect(adapter.requests, hasLength(1));
  });

  for (final (ApiException failure, int? status) in <(ApiException, int?)>[
    (
      const ApiException(
        kind: ApiFailureKind.network,
        message: 'Không có kết nối mạng.',
      ),
      null,
    ),
    (
      const ApiException(
        kind: ApiFailureKind.unavailable,
        message: 'Máy chủ đang khởi động.',
        status: 503,
      ),
      503,
    ),
    (
      const ApiException(
        kind: ApiFailureKind.unauthorized,
        message: 'Hết hạn.',
        status: 401,
      ),
      401,
    ),
  ]) {
    test('an expired token with a refresh failing on $status', () async {
      final FakeTokenProvider provider = FakeTokenProvider()
        ..expiry = DateTime.now().toUtc().subtract(const Duration(minutes: 5))
        ..refreshCompleter = Completer<bool>();
      final FakeHttpAdapter adapter = FakeHttpAdapter(
        (_) async => jsonResponse(<String, String>{'ok': 'yes'}),
      );
      final Future<Map<String, dynamic>> request = makeClient(
        adapter,
        provider,
      ).get('/protected');
      final Future<void> expectation = expectLater(
        request,
        throwsA(
          isA<ApiException>()
              .having((ApiException e) => e.status, 'status', status)
              .having((ApiException e) => e.kind, 'kind', failure.kind),
        ),
      );
      provider.refreshCompleter!.completeError(failure);
      await expectation;
      expect(adapter.requests, isEmpty);
    });
  }

  test('a late 401 from the old token reuses a completed refresh', () async {
    final FakeTokenProvider provider = FakeTokenProvider();
    provider.refreshCompleter = Completer<bool>();
    final Completer<ResponseBody> late401 = Completer<ResponseBody>();
    int oldRequests = 0;
    final FakeHttpAdapter adapter = FakeHttpAdapter((
      RequestOptions options,
    ) async {
      if (options.headers['Authorization'] == 'Bearer old-token') {
        oldRequests++;
        if (oldRequests == 1) {
          return jsonResponse(<String, String>{
            'message': 'expired',
          }, statusCode: 401);
        }
        return late401.future;
      }
      return jsonResponse(<String, String>{'ok': 'yes'});
    });
    final ApiClient client = makeClient(adapter, provider);
    final Future<Map<String, dynamic>> first = client.get('/protected');
    for (int attempt = 0; attempt < 10 && adapter.requests.isEmpty; attempt++) {
      await Future<void>.delayed(Duration.zero);
    }
    final Future<Map<String, dynamic>> second = client.get('/protected');
    for (
      int attempt = 0;
      attempt < 10 && adapter.requests.length < 2;
      attempt++
    ) {
      await Future<void>.delayed(Duration.zero);
    }
    provider.refreshCompleter!.complete(true);
    late401.complete(
      jsonResponse(<String, String>{'message': 'expired'}, statusCode: 401),
    );

    await Future.wait(<Future<Map<String, dynamic>>>[first, second]);

    expect(provider.refreshCalls, 1);
    expect(adapter.requests, hasLength(4));
    expect(adapter.requests.last.headers['Authorization'], 'Bearer new-token');
  });

  test(
    'pre-emptively refreshes an expiring token but skips auth endpoints',
    () async {
      final FakeTokenProvider provider = FakeTokenProvider();
      provider.expiry = DateTime.now().toUtc().add(const Duration(seconds: 10));
      final FakeHttpAdapter adapter = FakeHttpAdapter(
        (_) async => jsonResponse(<String, String>{'ok': 'yes'}),
      );
      final ApiClient client = makeClient(adapter, provider);

      await client.get('/protected');
      expect(provider.refreshCalls, 1);
      provider.expiry = DateTime.now().toUtc().subtract(
        const Duration(minutes: 1),
      );
      await client.post(
        '/auth/mobile/refresh',
        body: <String, String>{'refreshToken': 'r'},
      );
      expect(provider.refreshCalls, 1);
    },
  );
}

ApiClient makeClient(FakeHttpAdapter adapter, FakeTokenProvider provider) {
  final Dio dio = Dio();
  dio.httpClientAdapter = adapter;
  return ApiClient(dio, const AppConfig(), tokenProvider: provider);
}
