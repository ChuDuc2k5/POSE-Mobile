part of 'api_client.dart';

class ApiUploadFile {
  const ApiUploadFile({
    required this.bytes,
    required this.filename,
    required this.contentType,
  });

  final List<int> bytes;
  final String filename;
  final String contentType;
}

extension ApiClientUpload on ApiClient {
  Future<Map<String, dynamic>> upload(
    String path, {
    required Map<String, String> fields,
    required String fileField,
    required List<int> bytes,
    required String filename,
    required String contentType,
    CancelToken? cancelToken,
  }) {
    return uploadFiles(
      path,
      fields: fields,
      fileField: fileField,
      files: <ApiUploadFile>[
        ApiUploadFile(
          bytes: bytes,
          filename: filename,
          contentType: contentType,
        ),
      ],
      cancelToken: cancelToken,
    );
  }

  Future<Map<String, dynamic>> uploadFiles(
    String path, {
    required Map<String, String> fields,
    required String fileField,
    required List<ApiUploadFile> files,
    CancelToken? cancelToken,
    Duration receiveTimeout = const Duration(seconds: 60),
  }) async {
    final bool authEndpoint = _isAuthEndpoint(path);
    if (!authEndpoint) await _refreshIfNeeded();
    final String? token = tokenProvider?.accessToken;
    if (!authEndpoint && tokenProvider != null && token == null) {
      throw _unauthorized();
    }
    Future<Response<dynamic>> request(String? requestToken) {
      final FormData form = FormData();
      for (final MapEntry<String, String> field in fields.entries) {
        form.fields.add(MapEntry<String, String>(field.key, field.value));
      }
      for (final ApiUploadFile file in files) {
        form.files.add(
          MapEntry<String, MultipartFile>(
            fileField,
            MultipartFile.fromBytes(
              file.bytes,
              filename: file.filename,
              contentType: DioMediaType.parse(file.contentType),
            ),
          ),
        );
      }
      return dio.post<dynamic>(
        path,
        data: form,
        cancelToken: cancelToken,
        options: Options(
          sendTimeout: path == '/ai/chat/images'
              ? const Duration(seconds: 90)
              : const Duration(seconds: 60),
          receiveTimeout: receiveTimeout,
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
      final Response<dynamic> response = await request(token);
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
}
