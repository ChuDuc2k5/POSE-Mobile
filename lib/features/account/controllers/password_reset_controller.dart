import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../auth/services/auth_api_service.dart';
import '../../auth/services/email_inbox_launcher.dart';

typedef PasswordClock = DateTime Function();
typedef PasswordTimerFactory = Timer Function(
  Duration duration,
  void Function(Timer timer) callback,
);

class PasswordResetController extends ChangeNotifier {
  PasswordResetController(
    this.auth,
    this.inbox,
    String email, {
    PasswordClock? clock,
    PasswordTimerFactory? timerFactory,
  }) : _email = email.trim(),
       _clock = clock ?? DateTime.now,
       _timerFactory = timerFactory ?? Timer.periodic;

  final AuthApiService auth;
  final EmailInboxLauncher inbox;
  final String _email;
  final PasswordClock _clock;
  final PasswordTimerFactory _timerFactory;
  bool _loading = false;
  String? _message;
  String? _error;
  DateTime? _retryAt;
  Timer? _timer;
  bool _disposed = false;
  bool _busy = false;

  String get email => _email;
  bool get loading => _loading;
  String? get message => _message;
  String? get error => _error;
  DateTime? get retryAt => _retryAt;
  bool get canResend => _retryAt == null || !_clock().isBefore(_retryAt!);
  Duration get retryRemaining {
    final DateTime? end = _retryAt;
    if (end == null) return Duration.zero;
    final Duration remaining = end.difference(_clock());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  Future<void> send() async {
    if (_busy) return;
    final DateTime? retryAt = _retryAt;
    if (retryAt != null && _clock().isBefore(retryAt)) return;
    if (_email.isEmpty) {
      _error = 'Không tìm thấy email trong phiên đăng nhập.';
      _notify();
      return;
    }
    _busy = true;
    _loading = true;
    _error = null;
    _notify();
    try {
      _message = await auth.forgot(_email);
      _retryAt = _clock().add(const Duration(seconds: 60));
      _startTimer();
    } catch (exception) {
      _error = _messageFor(
        exception,
        'Không thể gửi liên kết đặt lại mật khẩu. Vui lòng thử lại.',
      );
      if (_isRateLimited(exception)) {
        _retryAt = _clock().add(const Duration(seconds: 60));
        _startTimer();
      }
    } finally {
      _loading = false;
      _busy = false;
      _notify();
    }
  }

  Future<bool> openInbox() async {
    try {
      await inbox.open();
      return true;
    } catch (_) {
      _error = 'Không tìm thấy ứng dụng email trên thiết bị này.';
      _notify();
      return false;
    }
  }

  void refreshCountdown() => _notify();

  void _startTimer() {
    _timer?.cancel();
    _timer = _timerFactory(const Duration(seconds: 1), (_) {
      if (_disposed) return;
      if (canResend) _timer?.cancel();
      _notify();
    });
  }

  bool _isRateLimited(Object exception) {
    return exception is ApiException &&
        (exception.status == 429 ||
            exception.kind == ApiFailureKind.rateLimited);
  }

  String _messageFor(Object exception, String fallback) {
    if (exception is ApiException && exception.message.isNotEmpty) {
      return exception.message;
    }
    return fallback;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
