import 'dart:io';
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import 'api_exception.dart';
import 'token_provider.dart';
import 'server_event.dart';

class ApiStream {
  const ApiStream({this.json, this.events})
    : assert((json == null) != (events == null));

  final Map<String, dynamic>? json;
  final Stream<ServerEvent>? events;
}

class ApiClient {
  ApiClient(this.dio, this.config, {this.tokenProvider}) {
    dio.options.baseUrl = config.apiBaseUrl;
    dio.options.connectTimeout = const Duration(seconds: 15);
    dio.options.receiveTimeout = const Duration(seconds: 20);
    dio.options.sendTimeout = const Duration(seconds: 20);
  }

  final Dio dio;
  final AppConfig config;
  final TokenProvider? tokenProvider;
  Future<bool>? _refreshing;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    CancelToken? cancelToken,
  }) {
    return _send('GET', path, query: query, cancelToken: cancelToken);
  }

  Future<Map<String, dynamic>> put(String path, {Map<String, dynamic>? body}) {
    return _send('PUT', path, body: body);
  }

  Future<Map<String, dynamic>> upload(
    String path, {
    required Map<String, String> fields,
    required String fileField,
    required List<int> bytes,
    required String filename,
    required String contentType,
    CancelToken? cancelToken,
  }) async {
    final bool authEndpoint = _isAuthEndpoint(path);
    if (!authEndpoint) await _refreshIfNeeded();
    final String? token = tokenProvider?.accessToken;
    if (!authEndpoint && tokenProvider != null && token == null) {
      throw _unauthorized();
    }
    Future<Response<dynamic>> request(String? requestToken) {
      final FormData form = FormData.fromMap(<String, dynamic>{
        ...fields,
        fileField: MultipartFile.fromBytes(
          bytes,
          filename: filename,
          contentType: DioMediaType.parse(contentType),
        ),
      });
      return dio.post<dynamic>(
        path,
        data: form,
        cancelToken: cancelToken,
        options: Options(
          sendTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
          contentType: Headers.multipartFormDataContentType,
          headers: <String, dynamic>{
            'X-POSE-Client': 'mobile',
            'Content-Type': null,
            if (requestToken != null) 'Authorization': 'Bearer $requestToken',
          },
        ),
      );
    }

    try {
      Response<dynamic> response = await request(token);
      return _mapResponse(response.data);
    } on DioException catch (exception) {
      if (!authEndpoint && exception.response?.statusCode == 401) {
        final bool refreshed = await _refreshToken();
        if (refreshed) {
          try {
            final Response<dynamic> response = await request(
              tokenProvider?.accessToken,
            );
            return _mapResponse(response.data);
          } on DioException catch (retryException) {
            throw await _mapDioExceptionAsync(retryException, authEndpoint);
          }
        }
        throw _unauthorized();
      }
      throw await _mapDioExceptionAsync(exception, authEndpoint);
    }
  }

  Future<ApiStream> postStream(
    String path, {
    required Map<String, dynamic> body,
    CancelToken? cancelToken,
  }) async {
    final bool authEndpoint = _isAuthEndpoint(path);
    if (!authEndpoint) await _refreshIfNeeded();
    final String? token = tokenProvider?.accessToken;
    if (!authEndpoint && tokenProvider != null && token == null) {
      throw _unauthorized();
    }
    Future<Response<dynamic>> request(String? requestToken) =>
        dio.post<dynamic>(
          path,
          data: body,
          cancelToken: cancelToken,
          options: Options(
            responseType: ResponseType.stream,
            receiveTimeout: const Duration(seconds: 90),
            headers: <String, String>{
              'X-POSE-Client': 'mobile',
              'Accept': 'text/event-stream',
              'Content-Type': 'application/json',
              if (requestToken != null) 'Authorization': 'Bearer $requestToken',
            },
          ),
        );
    try {
      final Response<dynamic> response = await request(token);
      return await _streamResponse(response);
    } on DioException catch (exception) {
      if (exception.type == DioExceptionType.cancel) {
        throw _cancelled();
      }
      if (!authEndpoint && exception.response?.statusCode == 401) {
        final bool refreshed = await _refreshToken();
        if (refreshed) {
          try {
            return await _streamResponse(
              await request(tokenProvider?.accessToken),
            );
          } on DioException catch (retryException) {
            if (retryException.type == DioExceptionType.cancel) {
              throw _cancelled();
            }
            throw await _mapDioExceptionAsync(retryException, authEndpoint);
          }
        }
        throw _unauthorized();
      }
      throw await _mapDioExceptionAsync(exception, authEndpoint);
    } on ApiException {
      rethrow;
    } on SocketException catch (exception) {
      throw _networkException(exception.toString());
    } on HttpException catch (exception) {
      throw _networkException(exception.toString());
    } on TimeoutException catch (exception) {
      throw _networkException(exception.toString());
    }
  }

  Future<ApiStream> _streamResponse(Response<dynamic> response) async {
    if (response.statusCode == null ||
        response.statusCode! < 200 ||
        response.statusCode! >= 300) {
      throw await _mapResponseError(response);
    }
    final dynamic data = response.data;
    if (data is Map) return ApiStream(json: Map<String, dynamic>.from(data));
    if (data is ResponseBody &&
        response.headers.value(Headers.contentTypeHeader)?.contains('json') ==
            true) {
      try {
        final String raw = await utf8.decoder
            .bind(data.stream.cast<List<int>>())
            .join();
        final dynamic decoded = jsonDecode(raw);
        if (decoded is Map) {
          return ApiStream(json: Map<String, dynamic>.from(decoded));
        }
      } on FormatException {
        // Use the standard malformed response below.
      }
      throw const ApiException(
        kind: ApiFailureKind.malformed,
        message: 'Dữ liệu từ máy chủ không hợp lệ.',
      );
    }
    final dynamic stream = data is ResponseBody ? data.stream : data;
    if (stream is Stream<List<int>>) {
      return ApiStream(events: _parseStream(stream));
    }
    throw const ApiException(
      kind: ApiFailureKind.malformed,
      message: 'Dữ liệu từ máy chủ không hợp lệ.',
    );
  }

  Stream<ServerEvent> _parseStream(Stream<List<int>> stream) async* {
    try {
      await for (final ServerEvent event in parseServerEvents(stream)) {
        yield event;
      }
    } on DioException catch (exception) {
      if (exception.type == DioExceptionType.cancel) {
        throw _cancelled();
      }
      if (exception.type == DioExceptionType.receiveTimeout) {
        throw _networkException(exception.message, timedOut: true);
      }
      if (exception.type == DioExceptionType.connectionError ||
          exception.error is SocketException ||
          exception.error is HandshakeException ||
          exception.error is HttpException) {
        throw _networkException(exception.message);
      }
      throw _mapDioException(exception, false);
    } on SocketException catch (exception) {
      throw _networkException(exception.toString());
    } on HttpException catch (exception) {
      throw _networkException(exception.toString());
    } on TimeoutException catch (exception) {
      throw _networkException(exception.toString());
    }
  }

  Future<ApiException> _mapResponseError(Response<dynamic> response) async {
    final Map<String, dynamic>? errorData = await _responseData(response);
    final String? message = errorData?['message'] is String
        ? errorData!['message'] as String
        : null;
    final String? code = errorData?['code'] is String
        ? errorData!['code'] as String
        : null;
    final DioException exception = DioException.badResponse(
      statusCode: response.statusCode ?? 0,
      requestOptions: response.requestOptions,
      response: response,
    );
    return ApiException(
      kind: _failureKind(response.statusCode, code, message, exception),
      message: message ?? 'Máy chủ chưa phản hồi. Vui lòng thử lại.',
      status: response.statusCode,
      code: code,
    );
  }

  Future<Map<String, dynamic>?> _responseData(
    Response<dynamic>? response,
  ) async {
    if (response == null) return null;
    final dynamic data = response.data;
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is! ResponseBody) return null;
    try {
      final String raw = await utf8.decoder
          .bind(data.stream.cast<List<int>>())
          .join();
      final dynamic decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } on FormatException {
      return null;
    } catch (_) {
      return null;
    }
  }

  ApiException _cancelled() {
    return const ApiException(
      kind: ApiFailureKind.cancelled,
      message: 'Đã huỷ yêu cầu.',
    );
  }

  ApiException _networkException(String? detail, {bool timedOut = false}) {
    return ApiException(
      kind: ApiFailureKind.network,
      message: timedOut
          ? 'Yêu cầu quá lâu. Vui lòng thử lại.'
          : 'Không có kết nối mạng. Vui lòng kiểm tra và thử lại.',
      code: detail,
      timedOut: timedOut,
    );
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? tokenOverride,
    CancelToken? cancelToken,
  }) {
    return _send(
      'POST',
      path,
      body: body,
      tokenOverride: tokenOverride,
      cancelToken: cancelToken,
    );
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) {
    return _send('PATCH', path, body: body);
  }

  Future<Map<String, dynamic>> delete(String path) {
    return _send('DELETE', path);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? tokenOverride,
    Map<String, String>? query,
    CancelToken? cancelToken,
    bool retried = false,
  }) async {
    final bool authEndpoint = _isAuthEndpoint(path);
    if (!authEndpoint && tokenOverride == null && !retried) {
      await _refreshIfNeeded();
    }
    final String? requestToken = tokenOverride ?? tokenProvider?.accessToken;
    if (!authEndpoint && tokenProvider != null && requestToken == null) {
      throw _unauthorized();
    }
    try {
      final Response<dynamic> response = await dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query,
        cancelToken: cancelToken,
        options: Options(
          method: method,
          headers: <String, String>{
            'X-POSE-Client': 'mobile',
            'Content-Type': 'application/json',
            if (requestToken != null) 'Authorization': 'Bearer $requestToken',
          },
        ),
      );
      return _mapResponse(response.data);
    } on DioException catch (exception) {
      final int? status = exception.response?.statusCode;
      if (!authEndpoint && !retried && status == 401) {
        final String? currentToken = tokenProvider?.accessToken;
        if (currentToken != null &&
            requestToken != null &&
            currentToken != requestToken) {
          return _send(
            method,
            path,
            body: body,
            tokenOverride: currentToken,
            query: query,
            cancelToken: cancelToken,
            retried: true,
          );
        }
        final bool refreshed = await _refreshToken();
        if (refreshed && tokenProvider?.accessToken != null) {
          return _send(
            method,
            path,
            body: body,
            query: query,
            cancelToken: cancelToken,
            retried: true,
          );
        }
        throw _unauthorized();
      }
      throw _mapDioException(exception, authEndpoint);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        kind: ApiFailureKind.malformed,
        message: 'Dữ liệu từ máy chủ không hợp lệ.',
      );
    }
  }

  Future<void> _refreshIfNeeded() async {
    final TokenProvider? provider = tokenProvider;
    final DateTime? expiresAt = provider?.expiresAt;
    if (provider == null || !provider.isSignedIn || expiresAt == null) {
      return;
    }
    if (!expiresAt.isBefore(
      DateTime.now().toUtc().add(const Duration(seconds: 60)),
    )) {
      return;
    }
    try {
      final bool refreshed = await _refreshToken();
      if (!refreshed && !_hasUsableCurrentToken(provider)) {
        throw _unauthorized();
      }
    } on ApiException catch (exception) {
      if (_hasUsableCurrentToken(provider) && exception.isNetworkFailure) {
        return;
      }
      if (!_hasUsableCurrentToken(provider)) {
        throw _unauthorized();
      }
      rethrow;
    } catch (_) {
      if (!_hasUsableCurrentToken(provider)) {
        throw _unauthorized();
      }
    }
  }

  bool _hasUsableCurrentToken(TokenProvider provider) {
    final DateTime? expiry = provider.expiresAt;
    return provider.isSignedIn &&
        provider.accessToken != null &&
        expiry != null &&
        expiry.isAfter(DateTime.now().toUtc());
  }

  Future<bool> _refreshToken() {
    final Future<bool>? currentRefresh = _refreshing;
    if (currentRefresh != null) {
      return currentRefresh;
    }
    final TokenProvider? provider = tokenProvider;
    if (provider == null || !provider.isSignedIn) {
      return Future<bool>.value(false);
    }
    final Future<bool> refresh = provider.refreshToken();
    _refreshing = refresh;
    refresh.then<void>(
      (_) {
        if (identical(_refreshing, refresh)) {
          _refreshing = null;
        }
      },
      onError: (Object exception, StackTrace stackTrace) {
        if (identical(_refreshing, refresh)) {
          _refreshing = null;
        }
      },
    );
    return refresh;
  }

  bool _isAuthEndpoint(String path) {
    return path.startsWith('/auth/') || path == '/auth';
  }

  Map<String, dynamic> _mapResponse(dynamic data) {
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw const ApiException(
      kind: ApiFailureKind.malformed,
      message: 'Dữ liệu từ máy chủ không hợp lệ.',
    );
  }

  ApiException _mapDioException(
    DioException exception,
    bool authEndpoint, {
    String? messageOverride,
    Map<String, dynamic>? decodedData,
  }) {
    final int? status = exception.response?.statusCode;
    final dynamic data = exception.response?.data;
    final Map<Object?, Object?>? errorData =
        decodedData ?? (data is Map ? data : null);
    final String? message = errorData?['message'] is String
        ? errorData!['message'] as String
        : null;
    final String? code = errorData?['code'] is String
        ? errorData!['code'] as String
        : null;
    final ApiFailureKind kind = _failureKind(status, code, message, exception);
    return ApiException(
      kind: kind,
      message:
          messageOverride ??
          message ??
          _defaultMessage(kind, status, authEndpoint, exception),
      status: status,
      code: code,
      timedOut: _isTimeout(exception),
    );
  }

  Future<ApiException> _mapDioExceptionAsync(
    DioException exception,
    bool authEndpoint,
  ) async {
    return _mapDioException(
      exception,
      authEndpoint,
      decodedData: await _responseData(exception.response),
    );
  }

  bool _isTimeout(DioException exception) {
    return exception.type == DioExceptionType.connectionTimeout ||
        exception.type == DioExceptionType.receiveTimeout ||
        exception.type == DioExceptionType.sendTimeout;
  }

  ApiFailureKind _failureKind(
    int? status,
    String? code,
    String? message,
    DioException exception,
  ) {
    if (exception.type == DioExceptionType.connectionError ||
        exception.type == DioExceptionType.connectionTimeout ||
        exception.type == DioExceptionType.receiveTimeout ||
        exception.type == DioExceptionType.sendTimeout ||
        (exception.type == DioExceptionType.unknown &&
            (exception.error is SocketException ||
                exception.error is HandshakeException))) {
      return ApiFailureKind.network;
    }
    if (status == 400) {
      return ApiFailureKind.validation;
    }
    if (status == 401) {
      return ApiFailureKind.unauthorized;
    }
    if (status == 403 &&
        message == 'Tài khoản quản trị chỉ sử dụng trên web.') {
      return ApiFailureKind.forbiddenAdmin;
    }
    if (status == 403 &&
        message == 'Tài khoản đã bị vô hiệu hóa hoặc phiên không còn hợp lệ.') {
      return ApiFailureKind.forbiddenDisabled;
    }
    if (status == 403) {
      return ApiFailureKind.forbidden;
    }
    if (status == 422 && code == 'FACEBOOK_EMAIL_REQUIRED') {
      return ApiFailureKind.facebookEmailRequired;
    }
    if (status == 429) {
      return ApiFailureKind.rateLimited;
    }
    if (status == 503) {
      return ApiFailureKind.unavailable;
    }
    return ApiFailureKind.unknown;
  }

  String _defaultMessage(
    ApiFailureKind kind,
    int? status,
    bool authEndpoint,
    DioException exception,
  ) {
    if (_isTimeout(exception)) {
      return 'Máy chủ phản hồi quá lâu. Vui lòng thử lại.';
    }
    if (kind == ApiFailureKind.network) {
      return 'Không có kết nối mạng. Vui lòng kiểm tra và thử lại.';
    }
    if (status != null && status >= 500) {
      return authEndpoint
          ? 'Dịch vụ tài khoản chưa khả dụng. Vui lòng thử lại sau.'
          : 'Máy chủ chưa phản hồi. Vui lòng thử lại.';
    }
    return 'Dữ liệu từ máy chủ không hợp lệ.';
  }

  ApiException _unauthorized() {
    return const ApiException(
      kind: ApiFailureKind.unauthorized,
      message: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
      status: 401,
    );
  }
}
