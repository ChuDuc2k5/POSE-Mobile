import 'package:flutter/foundation.dart';

import '../controllers/profile_controller.dart';
import '../models/profile.dart';

class NotificationSettingsController extends ChangeNotifier {
  NotificationSettingsController(this._profile);

  final ProfileController _profile;
  bool _loading = false;
  bool _saving = false;
  String? _error;
  String? _message;
  bool _disposed = false;

  bool get loading => _loading || _profile.loading;
  bool get saving => _saving;
  String? get error => _error;
  String? get message => _message;
  ProfileController get profile => _profile;
  bool get enabled => _profile.profile?.notificationsEnabled ?? true;

  Future<void> load({bool force = false}) async {
    if (_loading) return;
    if (!force && _profile.profile != null) return;
    _loading = true;
    _error = null;
    _notify();
    await _profile.load(force: force);
    if (!_disposed) {
      _loading = false;
      _error = _profile.profile == null
          ? _profile.error ??
                'Không thể tải cài đặt thông báo. Vui lòng thử lại.'
          : null;
      _notify();
    }
  }

  Future<void> retry() => load(force: true);

  Future<void> setEnabled(bool value) async {
    final Profile? old = _profile.profile;
    if (old == null || _saving) return;
    _saving = true;
    _error = null;
    _message = null;
    _profile.replace(old.copyWith(notificationsEnabled: value));
    _notify();
    final String? result = await _profile.save(notificationsEnabled: value);
    if (_disposed) return;
    if (result != null) {
      final Profile? current = _profile.profile;
      if (current != null && current.notificationsEnabled == value) {
        _profile.replace(
          current.copyWith(notificationsEnabled: old.notificationsEnabled),
        );
      }
      _error = result;
      _message = result;
    }
    _saving = false;
    _notify();
  }

  String? takeMessage() {
    final String? value = _message;
    _message = null;
    return value;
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
