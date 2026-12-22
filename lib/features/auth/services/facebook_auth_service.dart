import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';

import '../../../core/network/api_exception.dart';
import '../models/session.dart';
import 'auth_api_service.dart';
import 'pkce.dart';
import 'social_auth_exception.dart';

abstract interface class WebAuthenticator {
  Future<String> authenticate({
    required String url,
    required String callbackUrlScheme,
  });
}

class FlutterWebAuthenticator implements WebAuthenticator {
  const FlutterWebAuthenticator();

  @override
  Future<String> authenticate({
    required String url,
    required String callbackUrlScheme,
  }) {
    return FlutterWebAuth2.authenticate(
      url: url,
      callbackUrlScheme: callbackUrlScheme,
    );
  }
}

class FacebookAuthService {
  FacebookAuthService(this.api, this.webAuthenticator);

  final AuthApiService api;
  final WebAuthenticator webAuthenticator;

  Future<Session> signIn({VoidCallback? onProviderComplete}) async {
    final String verifier = Pkce.verifier();
    try {
      final String url = await api.facebookStart(Pkce.challenge(verifier));
      final Uri loginUri = Uri.tryParse(url) ?? Uri();
      if (loginUri.scheme != 'https' || loginUri.host.isEmpty) {
        throw const ApiException(
          kind: ApiFailureKind.malformed,
          message: 'Dữ liệu từ máy chủ không hợp lệ.',
        );
      }
      final String callback = await webAuthenticator.authenticate(
        url: url,
        callbackUrlScheme: 'terava',
      );
      final Uri callbackUri = Uri.tryParse(callback) ?? Uri();
      if (callbackUri.scheme != 'terava' ||
          callbackUri.host != 'auth-callback') {
        throw const ApiException(
          kind: ApiFailureKind.malformed,
          message: 'Dữ liệu từ máy chủ không hợp lệ.',
        );
      }
      final Map<String, String> parameters = _callbackParameters(callbackUri);
      final String? error = parameters['error'];
      final String? description = parameters['error_description'];
      if (_isEmailError(description)) {
        throw const ApiException(
          kind: ApiFailureKind.facebookEmailRequired,
          message: 'TERAVA cần email để tạo tài khoản. Hãy cho phép chia sẻ email từ Facebook hoặc đăng ký bằng email.',
          status: 422,
          code: 'FACEBOOK_EMAIL_REQUIRED',
        );
      }
      if (error == 'access_denied') {
        throw const SocialAuthException(
          SocialAuthFailureKind.cancelled,
          'Bạn đã huỷ đăng nhập.',
        );
      }
      if (error != null || description != null) {
        throw const SocialAuthException(
          SocialAuthFailureKind.failed,
          'Không thể đăng nhập bằng Facebook. Vui lòng thử lại.',
        );
      }
      final String? code = parameters['code'];
      if (code == null || code.isEmpty) {
        throw const SocialAuthException(
          SocialAuthFailureKind.failed,
          'Không thể đăng nhập bằng Facebook. Vui lòng thử lại.',
        );
      }
      onProviderComplete?.call();
      return await api.facebook(code, verifier);
    } on PlatformException catch (exception) {
      if (exception.code.toUpperCase() == 'CANCELED') {
        throw const SocialAuthException(
          SocialAuthFailureKind.cancelled,
          'Bạn đã huỷ đăng nhập.',
        );
      }
      throw const SocialAuthException(
        SocialAuthFailureKind.failed,
        'Không thể đăng nhập bằng Facebook. Vui lòng thử lại.',
      );
    } on SocialAuthException {
      rethrow;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const SocialAuthException(
        SocialAuthFailureKind.failed,
        'Không thể đăng nhập bằng Facebook. Vui lòng thử lại.',
      );
    }
  }

  bool _isEmailError(String? description) {
    return description != null && description.toLowerCase().contains('email');
  }

  Map<String, String> _callbackParameters(Uri callback) {
    final Map<String, String> values = <String, String>{
      ...callback.queryParameters,
    };
    if (callback.fragment.isNotEmpty) {
      values.addAll(Uri.splitQueryString(callback.fragment));
    }
    return values;
  }
}
