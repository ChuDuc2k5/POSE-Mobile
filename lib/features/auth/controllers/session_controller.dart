import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/token_provider.dart';
import '../models/role.dart';
import '../models/session.dart';
import '../services/auth_api_service.dart';
import '../services/session_storage.dart';

enum SessionStatus { restoring, signedOut, signedIn, offline }

class SessionController extends ChangeNotifier implements TokenProvider {
  SessionController(
    this.storage, {
    required this.api,
    required this.googleSignOut,
    this.clock = _now,
  });

  final SessionStorage storage;
  final AuthApiService api;
  final Future<void> Function() googleSignOut;
  final Clock clock;
  Future<void> Function()? beforeSignOut;
  Session? _session;
  SessionStatus _status = SessionStatus.restoring;
  String? _reason;
  ApiFailureKind? _failure;
  bool _disposed = false;
  int _generation = 0;
  bool _deleted = false;
  Future<void>? _restoreFuture;
  Future<void> _storageQueue = Future<void>.value();

  Session? get session => _session;

  SessionStatus get status => _status;

  String? get reason => _reason;

  ApiFailureKind? get failure => _failure;

  @override
  String? get accessToken => _session?.accessToken;

  @override
  DateTime? get expiresAt => _session?.expiresAt;

  @override
  bool get isSignedIn => _session != null && _status == SessionStatus.signedIn;

  bool get ready => _status != SessionStatus.restoring;

  UserRole? get role => _session?.role;

  String? get name => _session?.user.name;

  String? get email => _session?.user.email;

  String? takeReason() {
    final String? value = _reason;
    _reason = null;
    return value;
  }

  Future<void> restore() {
    final Future<void>? currentRestore = _restoreFuture;
    if (currentRestore != null) {
      return currentRestore;
    }
    final Future<void> restoreFuture = _restoreInternal();
    _restoreFuture = restoreFuture;
    restoreFuture.then<void>(
      (_) {
        if (identical(_restoreFuture, restoreFuture)) {
          _restoreFuture = null;
        }
      },
      onError: (Object exception, StackTrace stackTrace) {
        if (identical(_restoreFuture, restoreFuture)) {
          _restoreFuture = null;
        }
      },
    );
    return restoreFuture;
  }

  Future<void> retry() async {
    _status = SessionStatus.restoring;
    _reason = null;
    _failure = null;
    _notify();
    await restore();
  }

  @override
  Future<bool> refreshToken() async {
    final Session? current = _session;
    if (current == null || _deleted || _status == SessionStatus.signedOut) {
      return false;
    }
    final int generation = _generation;
    try {
      final Session refreshed = await api.refresh(current.refreshToken);
      if (generation != _generation || _session == null) {
        return false;
      }
      _session = refreshed;
      _status = SessionStatus.signedIn;
      _reason = null;
      _failure = null;
      await _writeSessionSafely(refreshed);
      if (generation != _generation || _session == null) {
        return false;
      }
      _notify();
      return true;
    } on ApiException catch (exception) {
      if (_clearsSession(exception)) {
        await _becomeSignedOut(_reasonForClear(exception), exception.kind);
      }
      rethrow;
    }
  }

  Future<void> setSession(Session value) async {
    _generation++;
    _session = value;
    _status = SessionStatus.signedIn;
    _reason = null;
    _failure = null;
    await _writeSessionSafely(value);
    _notify();
  }

  Future<void> signOut() async {
    final Session? current = _session;
    final int signOutGeneration = _generation;
    if (current != null) {
      final Future<void> Function()? callback = beforeSignOut;
      if (callback != null) {
        try {
          await callback().timeout(const Duration(seconds: 3));
        } catch (_) {}
      }
    }
    if (current != null &&
        (_session != current || _generation != signOutGeneration)) {
      try {
        await api.signOut(current.accessToken);
      } catch (_) {}
      return;
    }
    _generation++;
    _session = null;
    _status = SessionStatus.signedOut;
    _reason = null;
    _failure = null;
    _notify();
    await _clearStorageSafely();
    if (current != null) {
      try {
        await api.signOut(current.accessToken);
      } catch (_) {}
    }
    try {
      await googleSignOut();
    } catch (_) {}
  }

  /// Signs out of an account that no longer exists. Its token is refused from
  /// now on, which must not be shown as an expired session.
  Future<void> signOutDeleted() async {
    _deleted = true;
    try {
      await signOut();
    } finally {
      _deleted = false;
    }
  }

  void acknowledgeFailure() {
    _reason = null;
    _failure = null;
    if (_status == SessionStatus.offline) {
      _status = SessionStatus.signedOut;
    }
    _notify();
  }

  Future<void> _restoreInternal() async {
    _status = SessionStatus.restoring;
    _notify();
    final Session? stored = await storage.read();
    if (stored == null) {
      _session = null;
      _status = SessionStatus.signedOut;
      _reason = null;
      _failure = null;
      _notify();
      return;
    }
    _session = stored;
    if (!stored.needsRefreshAt(clock())) {
      _status = SessionStatus.signedIn;
      _reason = null;
      _failure = null;
      _notify();
      return;
    }
    try {
      await refreshToken();
    } on ApiException catch (exception) {
      if (_clearsSession(exception)) {
        await _becomeSignedOut(_reasonForClear(exception), exception.kind);
      } else {
        _status = SessionStatus.offline;
        _reason = _offlineReason(exception);
        _failure = exception.kind;
        _notify();
      }
    } catch (_) {
      _status = SessionStatus.offline;
      _reason = 'Không có kết nối mạng. Vui lòng kiểm tra và thử lại.';
      _failure = ApiFailureKind.network;
      _notify();
    }
  }

  String _offlineReason(ApiException exception) {
    if (exception.timedOut ||
        const <int>{502, 503, 504}.contains(exception.status)) {
      return 'Máy chủ đang khởi động. Vui lòng thử lại sau ít giây.';
    }
    return exception.isNetworkFailure
        ? 'Không có kết nối mạng. Vui lòng kiểm tra và thử lại.'
        : exception.message;
  }

  bool _clearsSession(ApiException exception) {
    return exception.status == 400 ||
        exception.status == 401 ||
        exception.status == 403;
  }

  String _reasonForClear(ApiException exception) {
    if (exception.status == 403) {
      return exception.message;
    }
    return 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
  }

  Future<void> _becomeSignedOut(String message, ApiFailureKind failure) async {
    _generation++;
    _session = null;
    _status = SessionStatus.signedOut;
    _reason = message;
    _failure = failure;
    await _clearStorageSafely();
    _notify();
  }

  Future<void> _writeSessionSafely(Session value) async {
    try {
      await _queueStorage(() => storage.write(value));
    } catch (_) {
      // The in-memory session remains authoritative until persistence works.
    }
  }

  Future<void> _clearStorageSafely() async {
    try {
      await _queueStorage(storage.clear);
    } catch (_) {}
  }

  Future<void> _queueStorage(Future<void> Function() operation) {
    final Future<void> next = _storageQueue.then((_) => operation());
    _storageQueue = next.catchError((Object exception) {});
    return next;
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

  static DateTime _now() {
    return DateTime.now().toUtc();
  }
}
