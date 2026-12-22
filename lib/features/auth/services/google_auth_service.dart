import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../models/session.dart';
import 'auth_api_service.dart';
import 'social_auth_exception.dart';

abstract interface class GoogleIdentityProvider {
  Future<void> initialize(String serverClientId);

  Future<String?> authenticate();

  Future<void> signOut();
}

class GoogleSignInProvider implements GoogleIdentityProvider {
  const GoogleSignInProvider(this.google);

  final GoogleSignIn google;

  @override
  Future<void> initialize(String serverClientId) {
    return google.initialize(serverClientId: serverClientId);
  }

  @override
  Future<String?> authenticate() async {
    final GoogleSignInAccount account = await google.authenticate();
    return account.authentication.idToken;
  }

  @override
  Future<void> signOut() {
    return google.signOut();
  }
}

class GoogleAuthService {
  GoogleAuthService(this.provider, this.api, this.config);

  final GoogleIdentityProvider provider;
  final AuthApiService api;
  final AppConfig config;
  bool _initialized = false;

  Future<Session> signIn({VoidCallback? onProviderComplete}) async {
    final String clientId = config.googleServerClientId.trim();
    if (clientId.isEmpty) {
      throw const ApiException(
        kind: ApiFailureKind.unavailable,
        message: 'Đăng nhập Google tạm thời chưa khả dụng.',
      );
    }
    try {
      if (!_initialized) {
        await provider.initialize(clientId);
        _initialized = true;
      }
      final String? idToken = await provider.authenticate();
      if (idToken == null || idToken.isEmpty) {
        throw const SocialAuthException(
          SocialAuthFailureKind.failed,
          'Không thể đăng nhập bằng Google. Vui lòng thử lại.',
        );
      }
      onProviderComplete?.call();
      return await api.google(idToken);
    } on GoogleSignInException catch (exception) {
      if (exception.code == GoogleSignInExceptionCode.canceled ||
          exception.code == GoogleSignInExceptionCode.interrupted) {
        throw const SocialAuthException(
          SocialAuthFailureKind.cancelled,
          'Bạn đã huỷ đăng nhập.',
        );
      }
      throw const SocialAuthException(
        SocialAuthFailureKind.failed,
        'Không thể đăng nhập bằng Google. Vui lòng thử lại.',
      );
    } on SocialAuthException {
      rethrow;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const SocialAuthException(
        SocialAuthFailureKind.failed,
        'Không thể đăng nhập bằng Google. Vui lòng thử lại.',
      );
    }
  }

  Future<void> signOut() {
    return provider.signOut();
  }
}
