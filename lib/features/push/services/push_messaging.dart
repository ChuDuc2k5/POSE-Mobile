import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';

import '../../../core/config/app_config.dart';
import '../models/push_message.dart';

const MethodChannel _nativePushChannel = MethodChannel('com.terava.app/push');

enum PushPermissionState { unavailable, notDetermined, denied, granted }

abstract interface class PushMessaging {
  bool get available;
  Future<void> initialize();
  Future<PushPermissionState> permissionState();
  Future<PushPermissionState> requestPermission();
  Future<void> setAutoInitEnabled(bool enabled);
  Future<String?> getToken();
  Stream<String> get onTokenRefresh;
  Stream<PushMessage> get onMessage;
  Stream<PushMessage> get onMessageOpenedApp;
  Future<PushMessage?> getInitialMessage();
  Future<void> deleteToken();
}

class FirebasePushMessaging implements PushMessaging {
  FirebasePushMessaging(this.config);

  final AppConfig config;
  FirebaseMessaging? _messaging;
  Future<void>? _initialization;
  bool _available = false;
  bool _nativeListening = false;
  final StreamController<PushMessage> _openedController =
      StreamController<PushMessage>.broadcast();

  @override
  bool get available => _available;

  @override
  Future<void> initialize() {
    final Future<void>? current = _initialization;
    if (current != null) return current;
    final Future<void> next = _initialize();
    _initialization = next;
    next.then<void>((_) {}, onError: (_, _) {});
    return next;
  }

  Future<void> _initialize() async {
    if (!config.hasFirebaseConfiguration) return;
    try {
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: config.firebaseApiKey,
          appId: config.firebaseAppId,
          messagingSenderId: config.firebaseSenderId,
          projectId: config.firebaseProjectId,
        ),
      );
      _messaging = FirebaseMessaging.instance;
      await _messaging!.setAutoInitEnabled(false);
      _available = true;
    } catch (_) {
      _messaging = null;
      _available = false;
    }
  }

  FirebaseMessaging get _plugin => _messaging!;

  @override
  Future<PushPermissionState> permissionState() async {
    if (!_available) return PushPermissionState.unavailable;
    final NotificationSettings settings = await _plugin
        .getNotificationSettings();
    return _permission(settings.authorizationStatus);
  }

  @override
  Future<PushPermissionState> requestPermission() async {
    if (!_available) return PushPermissionState.unavailable;
    final NotificationSettings settings = await _plugin.requestPermission();
    return _permission(settings.authorizationStatus);
  }

  PushPermissionState _permission(AuthorizationStatus status) {
    return switch (status) {
      AuthorizationStatus.authorized ||
      AuthorizationStatus.provisional => PushPermissionState.granted,
      AuthorizationStatus.denied ||
      AuthorizationStatus.deniedPermanently => PushPermissionState.denied,
      AuthorizationStatus.notDetermined => PushPermissionState.notDetermined,
    };
  }

  @override
  Future<void> setAutoInitEnabled(bool enabled) async {
    if (_available) await _plugin.setAutoInitEnabled(enabled);
  }

  @override
  Future<String?> getToken() async {
    if (!_available) return null;
    try {
      // Only a signed-in account asks for the token: message cards may show again.
      await _nativePushChannel.invokeMethod<void>('allowMessages');
    } catch (_) {}
    // The backend contract requires the FCM token, not the newer FID.
    return _plugin.getToken(); // ignore: deprecated_member_use, reason: FCM token is the backend registration credential.
  }

  @override
  Stream<String> get onTokenRefresh => _available
      ? _plugin
            .onTokenRefresh // ignore: deprecated_member_use, reason: the backend needs token rotation events.
      : const Stream<String>.empty();

  @override
  Stream<PushMessage> get onMessage => _available
      ? FirebaseMessaging.onMessage.map(_fromRemote)
      : const Stream<PushMessage>.empty();

  @override
  Stream<PushMessage> get onMessageOpenedApp {
    if (!_available) return const Stream<PushMessage>.empty();
    unawaited(_listenForNativeMessageTaps());
    return _openedController.stream;
  }

  @override
  Future<PushMessage?> getInitialMessage() async {
    if (!_available) return null;
    final RemoteMessage? message = await _plugin.getInitialMessage();
    return message == null ? null : _fromRemote(message);
  }

  @override
  Future<void> deleteToken() async {
    if (!_available) return;
    try {
      await _nativePushChannel.invokeMethod<void>('clearAll');
    } catch (_) {}
    await _plugin.deleteToken(); // ignore: deprecated_member_use, reason: sign-out must delete the FCM token itself.
  }

  PushMessage _fromRemote(RemoteMessage message) {
    return PushMessage(
      title: message.notification?.title ?? _dataString(message.data['title']),
      body: message.notification?.body ?? _dataString(message.data['body']),
      data: Map<String, dynamic>.from(message.data),
      id: message.messageId,
    );
  }

  String _dataString(Object? value) => value is String ? value : '';

  Future<void> _listenForNativeMessageTaps() async {
    if (_nativeListening) return;
    _nativeListening = true;
    FirebaseMessaging.onMessageOpenedApp.listen(
      (RemoteMessage message) => _openedController.add(_fromRemote(message)),
    );
    _nativePushChannel.setMethodCallHandler((MethodCall call) async {
      if (call.method != 'messageOpened' || call.arguments is! Map) {
        return null;
      }
      final Map<Object?, Object?> raw = Map<Object?, Object?>.from(
        call.arguments as Map,
      );
      final Map<String, dynamic> data = <String, dynamic>{};
      raw.forEach((Object? key, Object? value) {
        if (key is String && value is String) data[key] = value;
      });
      final String? title = data.remove('title');
      final String? body = data.remove('body');
      _openedController.add(
        PushMessage(
          title: title ?? '',
          body: body ?? '',
          data: data,
          id: data['notificationId'] as String?,
        ),
      );
      return null;
    });
    try {
      await _nativePushChannel.invokeMethod<void>('listen');
    } catch (_) {
      // Native push is optional and may not exist on another platform.
    }
  }

  String get platform => Platform.isAndroid ? 'android' : 'ios';
}

extension PushNativeNotificationCleanup on PushMessaging {
  Future<void> clearNativeConversation(String conversationId) async {
    if (this is! FirebasePushMessaging) return;
    try {
      await _nativePushChannel.invokeMethod<void>(
        'clearConversation',
        <String, String>{'id': conversationId},
      );
    } catch (_) {}
  }
}
