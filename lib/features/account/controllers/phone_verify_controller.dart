import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/profile.dart';
import '../services/account_service.dart';
import 'profile_controller.dart';

typedef PhoneClock = DateTime Function();
typedef PhoneTimerFactory = Timer Function(
  Duration duration,
  void Function(Timer timer) callback,
);

class PhoneVerifyController extends ChangeNotifier {
  PhoneVerifyController(
    this.service,
    this.profile, {
    PhoneClock? clock,
    PhoneTimerFactory? timerFactory,
  }) : _clock = clock ?? DateTime.now,
       _timerFactory = timerFactory ?? Timer.periodic {
    final Profile? initial = profile.profile;
    _needsProfileLoad = initial == null;
    _savedPhone = _normaliseStored(initial?.phone);
    _phone = formatNational(initial?.phone ?? '');
    _initiallyVerified = initial?.phoneVerified == true;
  }
  final AccountService service;
  final ProfileController profile;
  final PhoneClock _clock;
  final PhoneTimerFactory _timerFactory;
  int _step = 1, _shakeNonce = 0;
  String _phone = '', _code = '';
  String? _error, _success, _savedPhone;
  bool _loading = false, _saved = false, _editing = false;
  bool _initiallyVerified = false, _disposed = false, _busy = false;
  DateTime? _resendAt;
  Timer? _timer;
  bool _needsProfileLoad = false, _profileLoadStarted = false;
  int get step => _step;
  String get phone => _phone;
  String get code => _code;
  String? get error => _error;
  String? get success => _success;
  bool get loading => _loading;
  bool get saved => _saved;
  int get shakeNonce => _shakeNonce;
  bool get isAlreadyVerified =>
      _initiallyVerified &&
      !_editing &&
      _normaliseStored(_phone) == _savedPhone;
  bool get canResend => _resendAt == null || !_clock().isBefore(_resendAt!);
  Duration get resendRemaining {
    final DateTime? end = _resendAt;
    if (end == null) return Duration.zero;
    final Duration remaining = end.difference(_clock());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  static String? normalize(String value) {
    final String compact = value.replaceAll(RegExp(r'[\s.-]'), '');
    String national;
    if (RegExp(r'^0[35789]\d{8}$').hasMatch(compact)) {
      national = compact.substring(1);
    } else if (RegExp(r'^(?:\+?84)[35789]\d{8}$').hasMatch(compact)) {
      national = compact.replaceFirst(RegExp(r'^\+?84'), '');
    } else if (RegExp(r'^[35789]\d{8}$').hasMatch(compact)) {
      national = compact;
    } else {
      return null;
    }
    return '+84$national';
  }

  static String formatNational(String value) {
    final String? normalised = normalize(value);
    String digits = normalised == null
        ? value.replaceAll(RegExp(r'\D'), '')
        : normalised.substring(3);
    if (digits.startsWith('84') && digits.length > 9) {
      digits = digits.substring(2);
    }
    if (digits.startsWith('0')) digits = digits.substring(1);
    if (digits.length > 9) digits = digits.substring(0, 9);
    final List<String> groups = <String>[];
    for (int start = 0; start < digits.length; start += 3) {
      groups.add(digits.substring(start, (start + 3).clamp(0, digits.length)));
    }
    return groups.join(' ');
  }

  static String formatInternational(String value) {
    final String? normalised = normalize(value);
    return normalised == null ? value : '+84 ${formatNational(normalised)}';
  }

  Future<void> ensureProfile() async {
    if (_needsProfileLoad && !_profileLoadStarted) {
      _profileLoadStarted = true;
      await profile.load();
      _needsProfileLoad = false;
    } else if (!_needsProfileLoad && profile.profile == null) {
      await profile.load();
    }
    if (_disposed) return;
    final current = profile.profile;
    if (current == null) {
      if (profile.error != null) {
        _error = profile.error;
        _notify();
      }
      return;
    }
    if (_savedPhone == null) {
      _savedPhone = _normaliseStored(current.phone);
      _initiallyVerified = current.phoneVerified;
    }
    if (_phone.isEmpty) {
      _phone = formatNational(current.phone);
      _notify();
    }
  }

  void setPhone(String value) {
    _phone = formatNational(value);
    _editing = true;
    _error = null;
    _notify();
  }

  void beginEditing() {
    _editing = true;
    _error = null;
    _notify();
  }

  bool validatePhone() {
    final bool valid = normalize(_phone) != null;
    if (!valid) {
      _error = 'Số điện thoại Việt Nam không hợp lệ.';
      _notify();
    }
    return valid;
  }

  Future<void> send() async {
    await ensureProfile();
    final String? normalised = normalize(_phone);
    if (normalised == null) {
      validatePhone();
      return;
    }
    if (_busy) return;
    _busy = true;
    _loading = true;
    _error = null;
    _notify();
    bool savedThisRequest = false;
    try {
      if (normalised != _savedPhone) {
        final String? message = await profile.save(phone: normalised);
        if (message != null) throw FormatException(message);
        _savedPhone = normalised;
        _saved = true;
        savedThisRequest = true;
      }
      await service.sendPhoneCode();
      _phone = formatNational(normalised);
      _step = 2;
      _code = '';
      _success = null;
      _error = null;
      _setResend(const Duration(seconds: 45));
    } catch (exception) {
      final String message = _messageFor(
        exception,
        'Không thể gửi mã xác minh. Vui lòng thử lại.',
      );
      if (_isRateLimited(exception)) _setResend(const Duration(seconds: 60));
      if (savedThisRequest) {
        _error = '$message\nSố đã được lưu nhưng chưa xác minh.';
        _step = 1;
      } else {
        _error = message;
      }
    } finally {
      _loading = false;
      _busy = false;
      _notify();
    }
  }

  Future<void> resend() async {
    if (!canResend || _busy) return;
    _busy = true;
    _loading = true;
    _error = null;
    _notify();
    try {
      await service.sendPhoneCode();
      _setResend(const Duration(seconds: 60));
    } catch (exception) {
      _error = _messageFor(
        exception,
        'Không thể gửi lại mã. Vui lòng thử lại.',
      );
      if (_isRateLimited(exception)) _setResend(const Duration(seconds: 60));
    } finally {
      _loading = false;
      _busy = false;
      _notify();
    }
  }

  Future<void> verify() async {
    if (_code.length != 6 || _busy) return;
    _busy = true;
    _loading = true;
    _error = null;
    _notify();
    try {
      final PhoneVerified verified = await service.verifyPhone(_code);
      _success = verified.message.isEmpty
          ? 'Đã xác minh số điện thoại.'
          : verified.message;
      profile.replace(verified.profile);
    } catch (exception) {
      _error = _messageFor(
        exception,
        'Mã xác minh không đúng. Vui lòng thử lại.',
      );
      _shakeNonce++;
      _code = '';
    } finally {
      _loading = false;
      _busy = false;
      _notify();
    }
  }

  void setCodeFromInput(String value) {
    final String digits = value.replaceAll(RegExp(r'\D'), '');
    final String next = digits.length > 6 ? digits.substring(0, 6) : digits;
    if (next == _code) return;
    _code = next;
    _error = null;
    _notify();
    if (_code.length == 6) unawaited(verify());
  }

  void addDigit(String value) => setCodeFromInput('$_code$value');
  void back() {
    if (_step != 2) return;
    _step = 1;
    _success = null;
    _error = null;
    _code = '';
    _notify();
  }

  void refreshCountdown() => _notify();
  void _setResend(Duration duration) {
    _resendAt = _clock().add(duration);
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = _timerFactory(const Duration(seconds: 1), (_) {
      if (_disposed) return;
      if (canResend) _timer?.cancel();
      _notify();
    });
  }

  String? _normaliseStored(String? value) =>
      value == null || value.isEmpty ? null : normalize(value);
  bool _isRateLimited(Object exception) =>
      exception is ApiException &&
      (exception.status == 429 || exception.kind == ApiFailureKind.rateLimited);

  String _messageFor(Object exception, String fallback) =>
      exception is ApiException && exception.message.isNotEmpty
      ? exception.message
      : exception is FormatException && exception.message.isNotEmpty
      ? exception.message
      : fallback;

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
