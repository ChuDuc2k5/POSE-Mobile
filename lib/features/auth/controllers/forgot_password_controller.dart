import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../services/auth_api_service.dart';
import 'auth_validators.dart';

class ForgotPasswordController extends ChangeNotifier {
  ForgotPasswordController(this.api);

  final AuthApiService api;
  bool busy = false;
  String? emailError;
  String? formError;
  String? successMessage;
  bool _disposed = false;

  Future<bool> submit(String email) async {
    if (busy) {
      return false;
    }
    emailError = AuthValidators.email(email);
    formError = null;
    successMessage = null;
    if (emailError != null) {
      _notify();
      return false;
    }
    busy = true;
    _notify();
    try {
      successMessage = await api.forgot(email);
      return true;
    } on ApiException catch (exception) {
      formError = exception.message;
      return false;
    } catch (_) {
      formError = 'Dịch vụ email tạm thời chưa khả dụng.';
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
