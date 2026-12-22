import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/user.dart';
import '../services/facebook_auth_service.dart';
import '../services/google_auth_service.dart';
import '../services/social_auth_exception.dart';
import 'auth_state.dart';
import 'auth_validators.dart';
import 'session_controller.dart';

class SocialAuthController extends ChangeNotifier {
  SocialAuthController(
    this.sessions,
    this.google,
    this.facebook, {
    this.successDelay = const Duration(seconds: 1),
    this.rateLimitCooldown = const Duration(seconds: 60),
  });

  final SessionController sessions;
  final GoogleAuthService google;
  final FacebookAuthService facebook;
  final Duration successDelay;
  final Duration rateLimitCooldown;
  AuthMethod activeMethod = AuthMethod.none;
  AuthStage stage = AuthStage.idle;
  AuthMethod completedMethod = AuthMethod.none;
  bool termsAccepted = false;
  String? termsError;
  String? formError;
  String? feedback;
  bool wasCancelled = false;
  ApiFailureKind? failure;
  final Set<AuthMethod> disabledMethods = <AuthMethod>{};
  AuthUser? signedInUser;
  bool _disposed = false;
  final Map<AuthMethod, Timer> _rateLimitTimers = <AuthMethod, Timer>{};

  bool get busy => activeMethod != AuthMethod.none;

  bool isDisabled(AuthMethod method) => disabledMethods.contains(method);

  void reset() {
    activeMethod = AuthMethod.none;
    stage = AuthStage.idle;
    formError = null;
    failure = null;
    feedback = null;
    wasCancelled = false;
    signedInUser = null;
    completedMethod = AuthMethod.none;
    _notify();
  }

  void clearFormError() {
    formError = null;
    failure = null;
    feedback = null;
    wasCancelled = false;
    _notify();
  }

  void setTerms(bool value) {
    termsAccepted = value;
    if (value) {
      termsError = null;
    }
    _notify();
  }

  Future<bool> signIn(AuthMethod method) async {
    if (busy || disabledMethods.contains(method)) {
      return false;
    }
    if (!termsAccepted) {
      termsError = AuthValidators.socialTermsMessage;
      _notify();
      return false;
    }
    activeMethod = method;
    stage = AuthStage.connecting;
    formError = null;
    failure = null;
    signedInUser = null;
    completedMethod = AuthMethod.none;
    termsError = null;
    feedback = null;
    wasCancelled = false;
    _notify();
    bool succeeded = false;
    try {
      void verifying() {
        stage = AuthStage.verifying;
        _notify();
      }

      final session = method == AuthMethod.google
          ? await google.signIn(onProviderComplete: verifying)
          : await facebook.signIn(onProviderComplete: verifying);
      stage = AuthStage.success;
      signedInUser = session.user;
      completedMethod = method;
      _notify();
      if (successDelay > Duration.zero) {
        await Future<void>.delayed(successDelay);
      }
      await sessions.setSession(session);
      succeeded = true;
      return true;
    } on SocialAuthException catch (exception) {
      if (exception.kind == SocialAuthFailureKind.cancelled) {
        feedback = exception.message;
        wasCancelled = true;
      } else {
        formError = exception.message;
      }
      return false;
    } on ApiException catch (exception) {
      failure = exception.kind;
      formError = exception.message;
      if (exception.kind == ApiFailureKind.rateLimited) {
        disabledMethods.add(method);
        _startRateLimitCooldown(method);
      }
      return false;
    } catch (_) {
      formError = 'Không thể đăng nhập. Vui lòng thử lại.';
      return false;
    } finally {
      activeMethod = AuthMethod.none;
      if (!succeeded) {
        stage = AuthStage.idle;
        signedInUser = null;
        completedMethod = AuthMethod.none;
      }
      _notify();
    }
  }

  void _startRateLimitCooldown(AuthMethod method) {
    _rateLimitTimers[method]?.cancel();
    _rateLimitTimers[method] = Timer(rateLimitCooldown, () {
      _rateLimitTimers.remove(method);
      disabledMethods.remove(method);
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
    for (final Timer timer in _rateLimitTimers.values) {
      timer.cancel();
    }
    _rateLimitTimers.clear();
    super.dispose();
  }
}
