import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../auth/controllers/session_controller.dart';
import '../services/account_service.dart';

class ProfileController extends ChangeNotifier {
  ProfileController(this._service, this._session);
  final AccountService _service;
  final SessionController _session;
  Profile? _profile;
  bool _loading = false;
  bool _saving = false;
  String? _error;
  String? _message;
  bool _disposed = false;
  int _generation = 0;

  Profile? get profile => _profile;
  bool get loading => _loading;
  bool get saving => _saving;
  String? get error => _error;
  String? get message => _message;
  AccountService get service => _service;
  SessionController get session => _session;

  Future<void> load({bool force = false}) async {
    if (_loading || (!force && _profile != null)) return;
    final int request = ++_generation;
    _loading = true;
    _error = null;
    _message = null;
    _notify();
    try {
      final ProfileResult result = await _service.profile();
      if (!_current(request)) return;
      _profile = result.profile;
      _message = result.message;
    } on ApiException catch (exception) {
      if (_current(request)) _error = exception.message;
    } catch (_) {
      if (_current(request)) {
        _error = 'Không thể tải thông tin tài khoản. Vui lòng thử lại.';
      }
    } finally {
      if (_current(request)) {
        _loading = false;
        _notify();
      }
    }
  }

  Future<String?> save({
    String? name,
    String? phone,
    bool? notificationsEnabled,
  }) async {
    final Profile? current = _profile;
    if (current == null) return 'Chưa tải thông tin tài khoản.';
    final int request = ++_generation;
    _saving = true;
    _error = null;
    _message = null;
    _notify();
    try {
      final ProfileResult result = await _service.updateProfile(
        name: name ?? current.name,
        phone: phone ?? current.phone,
        notificationsEnabled:
            notificationsEnabled ?? current.notificationsEnabled,
        version: current.version,
      );
      if (!_current(request)) return null;
      _profile = result.profile;
      _message = result.message;
      return null;
    } on ApiException catch (exception) {
      if (_current(request)) {
        _error = exception.message;
        if (exception.status == 409) await _reloadAfterConflict(request);
      }
      return exception.message;
    } catch (_) {
      const String message = 'Không thể lưu thay đổi. Vui lòng thử lại.';
      if (_current(request)) _error = message;
      return message;
    } finally {
      if (_current(request)) {
        _saving = false;
        _notify();
      }
    }
  }

  void replace(Profile value) {
    _profile = value;
    _error = null;
    _message = null;
    _notify();
  }

  void clear() {
    _generation++;
    _profile = null;
    _loading = false;
    _saving = false;
    _error = null;
    _notify();
  }

  Future<void> _reloadAfterConflict(int request) async {
    try {
      final ProfileResult result = await _service.profile();
      if (_current(request)) _profile = result.profile;
    } catch (_) {}
  }

  bool _current(int request) => !_disposed && request == _generation;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
