import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:pose_mobile/core/network/token_provider.dart';
import 'package:pose_mobile/core/storage/secure_store.dart';

class MemorySecureStore implements SecureStore {
  final Map<String, String> values = <String, String>{};
  bool throwOnClear = false;
  bool throwOnWrite = false;

  @override
  Future<String?> read(String key) async {
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (throwOnWrite) {
      throw StateError('write failed');
    }
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    if (throwOnClear) {
      throw StateError('clear failed');
    }
    values.remove(key);
  }
}

class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(Object body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>['application/json'],
    },
  );
}

ResponseBody textResponse(String body, {int statusCode = 200}) {
  return ResponseBody.fromString(body, statusCode);
}

class FakeTokenProvider implements TokenProvider {
  String? token = 'old-token';
  DateTime? expiry = DateTime.now().toUtc().add(const Duration(hours: 1));
  bool signedIn = true;
  int refreshCalls = 0;
  Completer<bool>? refreshCompleter;

  @override
  String? get accessToken => token;

  @override
  DateTime? get expiresAt => expiry;

  @override
  bool get isSignedIn => signedIn;

  @override
  Future<bool> refreshToken() {
    refreshCalls++;
    final Completer<bool>? pending = refreshCompleter;
    if (pending != null) {
      return pending.future.then((bool result) {
        if (result) {
          token = 'new-token';
        }
        return result;
      });
    }
    token = 'new-token';
    return Future<bool>.value(true);
  }
}
