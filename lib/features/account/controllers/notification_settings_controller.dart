import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../push/services/push_messaging.dart';
import '../../push/services/push_settings_launcher.dart';
import '../controllers/profile_controller.dart';
import '../models/profile.dart';

class NotificationSettingsController extends ChangeNotifier
    with WidgetsBindingObserver {
  NotificationSettingsController(this._profile, {this.push, this.launcher}) {
    if (push != null) WidgetsBinding.instance.addObserver(this);
  }

  final ProfileController _profile;
  final PushMessaging? push;
  final PushSettingsLauncher? launcher;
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
  bool get notificationsBlocked =>
      push?.available == true && _permission == PushPermissionState.denied;
  PushPermissionState _permission = PushPermissionState.unavailable;

  Future<void> load({bool force = false}) async {
    if (_loading) return;
    if (!force && _profile.profile != null) {
      await recheckPermission();
      return;
    }
    _loading = true;
    _error = null;
    _notify();
    await _profile.load(force: force);
    await recheckPermission();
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

  Future<void> recheckPermission() async {
    final PushMessaging? currentPush = push;
    if (currentPush == null) return;
    try {
      await currentPush.initialize();
      if (currentPush.available) {
        _permission = await currentPush.permissionState();
      }
    } catch (_) {
      _permission = PushPermissionState.unavailable;
    }
    _notify();
  }

  Future<void> openSystemSettings() async {
    try {
      await launcher?.open();
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(recheckPermission());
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
    if (push != null) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
