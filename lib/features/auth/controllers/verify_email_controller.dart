import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../services/auth_api_service.dart';
import '../services/email_inbox_launcher.dart';

class VerifyEmailController extends ChangeNotifier {
  VerifyEmailController(this.api, this.emailInbox);

  final AuthApiService api;
  final EmailInboxLauncher emailInbox;
  Timer? _timer;
  String email = '';
  int seconds = 0;
  bool busy = false;
  bool openingInbox = false;
  String? error;
  String? successMessage;
  bool _disposed = false;

  void start(String address) {
    email = address.trim().toLowerCase();
    _restartCountdown();
    _notify();
  }

  Future<void> openInbox() async {
    if (openingInbox) {
      return;
    }
    error = null;
    openingInbox = true;
    _notify();
    try {
      await emailInbox.open();
    } catch (_) {
      error = 'Không thể mở ứng dụng email. Vui lòng kiểm tra email thủ công.';
      _notify();
    } finally {
      openingInbox = false;
      _notify();
    }
  }

  Future<bool> resend() async {
    if (seconds > 0 || busy || email.isEmpty) {
      return false;
    }
    busy = true;
    error = null;
    successMessage = null;
    _notify();
    try {
      successMessage = await api.resend(email);
      _restartCountdown();
      return true;
    } on ApiException catch (exception) {
      error = exception.message;
      return false;
    } catch (_) {
      error = 'Chưa thể gửi lại email. Vui lòng thử lại.';
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  void _restartCountdown() {
    _timer?.cancel();
    seconds = 45;
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (_disposed) {
        timer.cancel();
        return;
      }
      seconds--;
      if (seconds <= 0) {
        timer.cancel();
      }
      _notify();
    });
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
