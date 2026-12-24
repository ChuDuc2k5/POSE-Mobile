import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../auth/controllers/session_controller.dart';
import '../services/account_service.dart';

class DeleteAccountController extends ChangeNotifier {
  DeleteAccountController(this.service, this.session, {required this.forget});

  final AccountService service;
  final SessionController session;

  /// Removes what this phone keeps about the account.
  final Future<void> Function(String userId) forget;

  /// Null until the server says how this account signs in.
  bool? requiresPassword;
  String? loadError;
  String? error;
  String? passwordError;
  bool understood = false;
  bool deleting = false;
  bool _disposed = false;

  Future<void> load() async {
    loadError = null;
    requiresPassword = null;
    _notify();
    try {
      requiresPassword = await service.deletionNeedsPassword();
    } on ApiException catch (exception) {
      loadError = exception.message;
    } catch (_) {
      loadError = 'Không thể tải thông tin tài khoản. Vui lòng thử lại.';
    }
    _notify();
  }

  void setUnderstood(bool value) {
    if (deleting) return;
    understood = value;
    _notify();
  }

  void passwordChanged() {
    if (passwordError == null) return;
    passwordError = null;
    _notify();
  }

  /// [onDeleted] runs before signing out, which leaves this screen.
  Future<void> confirm(
    String password, {
    required VoidCallback onDeleted,
  }) async {
    final bool? needsPassword = requiresPassword;
    final String? userId = session.session?.user.id;
    if (deleting || !understood || needsPassword == null || userId == null) {
      return;
    }
    error = null;
    passwordError = null;
    if (needsPassword && password.isEmpty) {
      passwordError = 'Vui lòng nhập mật khẩu.';
      _notify();
      return;
    }
    deleting = true;
    _notify();
    try {
      await service.deleteAccount(password: needsPassword ? password : null);
    } on ApiException catch (exception) {
      deleting = false;
      switch (exception.code) {
        case 'PASSWORD_WRONG':
          passwordError = exception.message;
        case 'PASSWORD_REQUIRED':
          requiresPassword = true;
          passwordError = exception.message;
        default:
          error = exception.message;
      }
      _notify();
      return;
    } catch (_) {
      deleting = false;
      error = 'Chưa thể xoá tài khoản. Vui lòng thử lại.';
      _notify();
      return;
    }
    onDeleted();
    try {
      await forget(userId);
    } catch (_) {
      // The account is gone; signing out matters more.
    }
    await session.signOutDeleted();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
