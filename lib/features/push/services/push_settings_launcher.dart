import 'dart:io';

import 'package:android_intent_plus/android_intent.dart';

abstract interface class PushSettingsLauncher {
  Future<void> open();
}

class AndroidPushSettingsLauncher implements PushSettingsLauncher {
  const AndroidPushSettingsLauncher({this.packageName = 'com.terava.app'});

  final String packageName;

  @override
  Future<void> open() async {
    if (!Platform.isAndroid) return;
    await AndroidIntent(
      action: 'android.settings.APP_NOTIFICATION_SETTINGS',
      arguments: <String, dynamic>{
        'android.provider.extra.APP_PACKAGE': packageName,
      },
    ).launch();
  }
}
