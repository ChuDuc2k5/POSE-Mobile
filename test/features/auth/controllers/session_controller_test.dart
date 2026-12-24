import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';
import 'package:pose_mobile/features/auth/models/role.dart';
import 'package:pose_mobile/features/auth/models/session.dart';
import 'package:pose_mobile/features/auth/models/user.dart';
import 'package:pose_mobile/features/auth/services/auth_api_service.dart';
import 'package:pose_mobile/features/auth/services/session_storage.dart';

import '../../../support/test_doubles.dart';

void main() {
  test('restoring without a stored session becomes signed out', () async {
    final SessionController controller = _controller(MemorySecureStore());

    await controller.restore();

    expect(controller.status, SessionStatus.signedOut);
    expect(controller.isSignedIn, isFalse);
  });

  test('restores a valid, non-expiring session as signed in', () async {
    final MemorySecureStore store = MemorySecureStore();
    final Session value = _session(DateTime.utc(2027));
    await SessionStorage(store).write(value);
    final SessionController controller = _controller(store);

    await controller.restore();

    expect(controller.status, SessionStatus.signedIn);
    expect(controller.role, UserRole.user);
  });

  test(
    'clears a session when startup refresh returns 400, 401, or 403',
    () async {
      for (final int status in <int>[400, 401, 403]) {
        final MemorySecureStore store = MemorySecureStore();
        await SessionStorage(store).write(_session(DateTime.utc(2020)));
        final SessionController controller = _controller(
          store,
          refreshResponse: jsonResponse(<String, String>{
            'message': 'expired',
          }, statusCode: status),
        );

        await controller.restore();

        expect(controller.status, SessionStatus.signedOut);
        expect(controller.session, isNull);
        expect(store.values, isEmpty);
        if (status == 403) {
          expect(controller.reason, 'expired');
        } else {
          expect(controller.reason, contains('Phiên đăng nhập đã hết hạn'));
        }
      }
    },
  );

  test('keeps an expired session and exposes offline on 429, 503, or network failure', () async {
    for (final Object failure in <Object>[
      jsonResponse(<String, String>{'message': 'busy'}, statusCode: 429),
      jsonResponse(<String, String>{'message': 'down'}, statusCode: 503),
      DioExceptionType.connectionTimeout,
      DioExceptionType.connectionError,
    ]) {
      final bool waking =
          failure == DioExceptionType.connectionTimeout ||
          failure is ResponseBody && failure.statusCode == 503;
      final MemorySecureStore store = MemorySecureStore();
      final Session value = _session(DateTime.utc(2020));
      await SessionStorage(store).write(value);
      final SessionController controller = _controller(
        store,
        refreshResponse: failure,
      );

      await controller.restore();

      expect(controller.status, SessionStatus.offline);
      expect(controller.session, isNotNull);
      expect(store.values, isNotEmpty);
      expect(
        controller.reason,
        waking
            ? 'Máy chủ đang khởi động. Vui lòng thử lại sau ít giây.'
            : 'Không có kết nối mạng. Vui lòng kiểm tra và thử lại.',
      );
    }
  });

  test(
    'sign out clears local state and calls Google even when API fails',
    () async {
      final MemorySecureStore store = MemorySecureStore();
      await SessionStorage(store).write(_session(DateTime.utc(2027)));
      int googleSignOutCalls = 0;
      final SessionController controller = _controller(
        store,
        refreshResponse: jsonResponse(<String, String>{'message': 'unused'}),
        signOutResponse: DioExceptionType.connectionError,
        googleSignOut: () async {
          googleSignOutCalls++;
        },
      );
      await controller.restore();

      await controller.signOut();

      expect(controller.status, SessionStatus.signedOut);
      expect(store.values, isEmpty);
      expect(googleSignOutCalls, 1);
    },
  );

  test(
    'sign-out sends the old token in Authorization through real Dio',
    () async {
      final MemorySecureStore store = MemorySecureStore();
      final List<RequestOptions> requests = <RequestOptions>[];
      final Dio dio = Dio();
      dio.httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
        requests.add(options);
        return jsonResponse(<String, String>{'message': 'ok'});
      });
      final SessionController controller = SessionController(
        SessionStorage(store),
        api: AuthApiService(ApiClient(dio, const AppConfig())),
        googleSignOut: () async {},
      );
      await controller.setSession(_session(DateTime.utc(2027)));

      await controller.signOut();

      final RequestOptions signOut = requests.singleWhere(
        (RequestOptions request) => request.path.endsWith('/signout'),
      );
      expect(signOut.headers['Authorization'], 'Bearer access-token');
      expect(store.values, isEmpty);
    },
  );

  test(
    'leaving a deleted account is not shown as an expired session',
    () async {
      final MemorySecureStore store = MemorySecureStore();
      final SessionController controller = _controller(
        store,
        refreshResponse: jsonResponse(<String, String>{
          'message': 'Phiên không tồn tại.',
        }, statusCode: 401),
        signOutResponse: DioExceptionType.connectionError,
      );
      await controller.setSession(_session(DateTime.utc(2027)));
      bool? refreshed;
      // Removing the push device answers 401, which asks for a new token.
      controller.beforeSignOut = () async {
        refreshed = await controller.refreshToken();
      };

      await controller.signOutDeleted();

      expect(refreshed, isFalse);
      expect(controller.status, SessionStatus.signedOut);
      expect(controller.reason, isNull);
      expect(controller.failure, isNull);
      expect(store.values, isEmpty);
    },
  );

  test('expired offline restore retries with the fake clock and stores the new token', () async {
    final MemorySecureStore store = MemorySecureStore();
    await SessionStorage(store).write(_session(DateTime.utc(2020)));
    bool online = false;
    final Dio dio = Dio();
    dio.httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
      if (!online) {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      }
      return jsonResponse(<String, dynamic>{
        'accessToken': 'new-access',
        'refreshToken': 'new-refresh',
        'expiresIn': 3600,
        'role': 'User',
        'user': <String, String>{'id': '1', 'email': 'u@e.com', 'name': 'U'},
      });
    });
    final SessionController controller = SessionController(
      SessionStorage(store),
      api: AuthApiService(ApiClient(dio, const AppConfig())),
      googleSignOut: () async {},
    );

    await controller.restore();
    expect(controller.status, SessionStatus.offline);
    online = true;
    await controller.retry();

    expect(controller.status, SessionStatus.signedIn);
    expect(controller.accessToken, 'new-access');
    expect(store.values.values.single, contains('new-access'));
  });

  test(
    'a refresh completing after sign out cannot write the session back',
    () async {
      final MemorySecureStore store = MemorySecureStore();
      await SessionStorage(store).write(_session(DateTime.utc(2020)));
      final Completer<ResponseBody> refreshCompleter =
          Completer<ResponseBody>();
      final SessionController controller = _controller(
        store,
        refreshResponse: refreshCompleter,
      );
      final Future<void> restoring = controller.restore();
      await Future<void>.delayed(Duration.zero);
      await controller.signOut();
      refreshCompleter.complete(
        jsonResponse(<String, dynamic>{
          'accessToken': 'new-access',
          'refreshToken': 'new-refresh',
          'expiresIn': 3600,
          'role': 'User',
          'user': <String, String>{'id': '1', 'email': 'u@e.com', 'name': 'U'},
        }),
      );
      await restoring;

      expect(controller.session, isNull);
      expect(store.values, isEmpty);
    },
  );

  test('storage write failure keeps the new session in memory', () async {
    final MemorySecureStore store = MemorySecureStore()..throwOnWrite = true;
    final SessionController controller = _controller(store);

    await controller.setSession(_session(DateTime.utc(2027)));

    expect(controller.status, SessionStatus.signedIn);
    expect(controller.session, isNotNull);
  });
}

SessionController _controller(
  MemorySecureStore store, {
  Object? refreshResponse,
  Object? signOutResponse,
  Future<void> Function()? googleSignOut,
}) {
  final Dio dio = Dio();
  dio.httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
    if (options.path.endsWith('/refresh') && refreshResponse != null) {
      if (refreshResponse is DioExceptionType) {
        throw DioException(requestOptions: options, type: refreshResponse);
      }
      if (refreshResponse is Completer<ResponseBody>) {
        return refreshResponse.future;
      }
      return refreshResponse as ResponseBody;
    }
    if (options.path.endsWith('/signout') &&
        signOutResponse is DioExceptionType) {
      throw DioException(requestOptions: options, type: signOutResponse);
    }
    return jsonResponse(<String, String>{'message': 'Đã đăng xuất.'});
  });
  final AuthApiService api = AuthApiService(ApiClient(dio, const AppConfig()));
  return SessionController(
    SessionStorage(store),
    api: api,
    googleSignOut: googleSignOut ?? () async {},
  );
}

Session _session(DateTime expiry) {
  return Session(
    accessToken: 'access-token',
    refreshToken: 'refresh-token',
    expiresAt: expiry,
    role: UserRole.user,
    user: const AuthUser(id: '1', email: 'u@e.com', name: 'U'),
  );
}
