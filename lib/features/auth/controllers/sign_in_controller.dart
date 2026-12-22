import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../services/auth_api_service.dart';
import 'auth_state.dart';
import 'auth_validators.dart';
import 'session_controller.dart';

class SignInController extends ChangeNotifier {
  SignInController(this.api, this.sessions);

  final AuthApiService api;
  final SessionController sessions;
  AuthMethod activeMethod = AuthMethod.none;
  String? emailError;
  String? passwordError;
  String? formError;
  ApiFailureKind? failure;
  bool _disposed = false;

  bool get busy => activeMethod != AuthMethod.none;

  void clearFormError() {
    formError = null;
    failure = null;
    _notify();
  }

  void reset() {
    activeMethod = AuthMethod.none;
    emailError = null;
    passwordError = null;
    formError = null;
    failure = null;
    _notify();
  }

  Future<bool> signIn(String email, String password) async {
    if (busy) {
      return false;
    }
    emailError = AuthValidators.email(email);
    passwordError = AuthValidators.password(password, signUp: false);
    formError = null;
    failure = null;
    if (emailError != null || passwordError != null) {
      _notify();
      return false;
    }
    activeMethod = AuthMethod.email;
    _notify();
    try {
      await sessions.setSession(await api.signIn(email, password));
      _notify();
      return true;
    } on ApiException catch (exception) {
      failure = exception.kind;
      formError = exception.message;
      return false;
    } catch (_) {
      failure = ApiFailureKind.unknown;
      formError = 'Không thể đăng nhập. Vui lòng thử lại.';
      return false;
    } finally {
      activeMethod = AuthMethod.none;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
