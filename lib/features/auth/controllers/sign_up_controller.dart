import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../services/auth_api_service.dart';
import 'auth_validators.dart';

class SignUpController extends ChangeNotifier {
  SignUpController(this.api);

  final AuthApiService api;
  bool busy = false;
  String? nameError;
  String? emailError;
  String? passwordError;
  String? confirmPasswordError;
  String? termsError;
  String? formError;
  bool _disposed = false;

  void clearFormError() {
    formError = null;
    _notify();
  }

  Future<bool> submit(
    String name,
    String email,
    String password,
    String confirmPassword,
    bool terms,
  ) async {
    if (busy) {
      return false;
    }
    nameError = AuthValidators.name(name);
    emailError = AuthValidators.email(email);
    passwordError = AuthValidators.password(password, signUp: true);
    confirmPasswordError = AuthValidators.confirmation(
      password,
      confirmPassword,
    );
    termsError = AuthValidators.terms(terms);
    formError = null;
    if (nameError != null ||
        emailError != null ||
        passwordError != null ||
        confirmPasswordError != null ||
        termsError != null) {
      _notify();
      return false;
    }
    busy = true;
    _notify();
    try {
      await api.signUp(
        name: name,
        email: email,
        password: password,
        confirmPassword: confirmPassword,
      );
      return true;
    } on ApiException catch (exception) {
      formError = exception.message;
      return false;
    } catch (_) {
      formError = 'Chưa thể xử lý đăng ký. Vui lòng thử lại sau.';
      return false;
    } finally {
      busy = false;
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
