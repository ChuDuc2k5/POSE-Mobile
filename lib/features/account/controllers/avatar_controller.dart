import 'dart:async';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/network/api_exception.dart';
import '../models/profile.dart';
import '../models/avatar_crop.dart';
import '../services/account_service.dart';
import 'profile_controller.dart';

export '../models/avatar_crop.dart';

const String oversizedAvatarMessage = 'Ảnh quá lớn. Vui lòng chọn ảnh khác.';
const String cannotOpenAvatarMessage = 'Không thể mở ảnh. Vui lòng thử lại.';

class AvatarController extends ChangeNotifier {
  AvatarController(this.service, this.profile, {AvatarPicker? picker})
    : picker = picker ?? ImagePickerAvatarPicker();

  final AccountService service;
  final ProfileController profile;
  final AvatarPicker picker;
  AvatarPick? _pick;
  bool _uploading = false;
  String? _error;
  String? _message;
  ui.Rect? _sourceRect;
  bool _disposed = false;
  Completer<void>? _activeInvalidation;
  CancelToken? _activeUploadCancel;

  AvatarPick? get pick => _pick;
  bool get uploading => _uploading;
  String? get error => _error;
  String? get message => _message;
  ui.Rect? get sourceRect => _sourceRect;

  Future<void> restoreLostData() async {
    _sourceRect = null;
    try {
      final AvatarPick? restored = await picker.retrieveLostData();
      if (_disposed) return;
      if (restored != null) {
        _pick = restored;
        _error = null;
        _notify();
      }
    } on PlatformException catch (exception) {
      if (_disposed) return;
      _error = permissionMessage(exception.code) ?? cannotOpenAvatarMessage;
      _notify();
    } catch (_) {
      if (_disposed) return;
      _error = cannotOpenAvatarMessage;
      _notify();
    }
  }

  Future<void> chooseCamera() => _choose(picker.camera);
  Future<void> chooseGallery() => _choose(picker.gallery);

  Future<void> _choose(Future<AvatarPick?> Function() action) async {
    try {
      final AvatarPick? result = await action();
      if (_disposed || result == null) return;
      _pick = result;
      _sourceRect = null;
      _error = null;
      _message = null;
      _notify();
    } on PlatformException catch (exception) {
      if (_disposed) return;
      _error = permissionMessage(exception.code) ?? cannotOpenAvatarMessage;
      _notify();
    } catch (_) {
      if (_disposed) return;
      _error = cannotOpenAvatarMessage;
      _notify();
    }
  }

  void setSourceRect(ui.Rect rect) {
    _sourceRect = rect;
    _notify();
  }

  void discard() {
    _pick = null;
    _sourceRect = null;
    _error = null;
    _message = null;
    _notify();
  }

  Future<bool> upload({ui.Rect? sourceRect}) async {
    if (_uploading) return false;
    final AvatarPick? selected = _pick;
    if (selected == null) return false;

    final String? userIdAtStart = profile.session.session?.user.id;
    Profile? current = profile.profile;
    if (current == null) {
      await profile.load(force: true, retryUnavailable: false);
      if (_disposed) return false;
      current = profile.profile;
    }
    if (current == null) {
      _error = profile.error ?? cannotOpenAvatarMessage;
      _notify();
      return false;
    }
    final Profile profileAtStart = current;

    bool stillBelongsToUser() {
      return !_disposed &&
          userIdAtStart != null &&
          profile.session.session?.user.id == userIdAtStart &&
          profile.profile != null;
    }

    final String contentType = selected.contentType.toLowerCase();
    if (contentType != 'image/jpeg' &&
        contentType != 'image/jpg' &&
        contentType != 'image/png' &&
        contentType != 'image/webp') {
      _error = unreadableAvatarMessage;
      _notify();
      return false;
    }

    _sourceRect = sourceRect ?? _sourceRect;
    _uploading = true;
    _error = null;
    _message = null;
    _notify();
    final Completer<void> invalidated = Completer<void>();
    final CancelToken uploadCancel = CancelToken();
    _activeInvalidation = invalidated;
    _activeUploadCancel = uploadCancel;
    void invalidateIfStale() {
      if (stillBelongsToUser()) return;
      if (!uploadCancel.isCancelled) {
        uploadCancel.cancel('Avatar upload no longer belongs to this session.');
      }
      if (!invalidated.isCompleted) invalidated.complete();
    }

    profile.session.addListener(invalidateIfStale);
    profile.addListener(invalidateIfStale);
    try {
      final Uint8List png = await _encodeWithinLimit(
        selected.bytes,
        _sourceRect,
      );
      if (!stillBelongsToUser()) return false;
      final Future<ProfileResult> request = service.uploadAvatar(
        bytes: png,
        version: profileAtStart.version,
        filename: 'avatar.png',
        contentType: 'image/png',
        cancelToken: uploadCancel,
      );
      final Object result = await Future.any<Object>(<Future<Object>>[
        request.then<Object>((value) => value),
        invalidated.future.then<Object>((_) => const _UploadInvalidated()),
      ]);
      if (result is _UploadInvalidated) return false;
      final ProfileResult uploaded = result as ProfileResult;
      if (!stillBelongsToUser()) return false;
      profile.replace(uploaded.profile);
      _message = uploaded.message;
      _pick = null;
      return true;
    } on ApiException catch (exception) {
      if (_disposed || !stillBelongsToUser()) return false;
      _error = exception.message;
      if (exception.status == 409) {
        await profile.load(force: true);
      }
      return false;
    } on FormatException catch (exception) {
      if (!_disposed) {
        _error = exception.message == oversizedAvatarMessage
            ? oversizedAvatarMessage
            : unreadableAvatarMessage;
      }
      return false;
    } catch (_) {
      if (!_disposed) _error = 'Không thể tải ảnh lên. Vui lòng thử lại.';
      return false;
    } finally {
      profile.session.removeListener(invalidateIfStale);
      profile.removeListener(invalidateIfStale);
      if (identical(_activeInvalidation, invalidated)) {
        _activeInvalidation = null;
      }
      if (identical(_activeUploadCancel, uploadCancel)) {
        _activeUploadCancel = null;
      }
      _uploading = false;
      _notify();
    }
  }

  Future<Uint8List> _encodeWithinLimit(
    Uint8List bytes,
    ui.Rect? sourceRect,
  ) async {
    try {
      for (final int size in <int>[512, 384, 256]) {
        final Uint8List png = await cropTo512Png(
          bytes,
          sourceRect: sourceRect,
          outputSize: size,
        );
        if (png.lengthInBytes <= 2 * 1024 * 1024) return png;
      }
      throw const FormatException(oversizedAvatarMessage);
    } catch (exception) {
      if (exception is FormatException) rethrow;
      throw const FormatException(unreadableAvatarMessage);
    }
  }

  static String? permissionMessage(String code) {
    if (code == 'camera_access_denied' || code == 'camera_access_restricted') {
      return 'TERAVA chưa được cấp quyền dùng máy ảnh. Hãy bật trong cài đặt của điện thoại.';
    }
    if (code == 'photo_access_denied') {
      return 'TERAVA chưa được cấp quyền dùng thư viện ảnh. Hãy bật trong cài đặt của điện thoại.';
    }
    return null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (!(_activeInvalidation?.isCompleted ?? true)) {
      _activeInvalidation!.complete();
    }
    _activeUploadCancel?.cancel('Avatar controller disposed.');
    super.dispose();
  }
}

class _UploadInvalidated {
  const _UploadInvalidated();
}
