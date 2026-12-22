import 'dart:io';

import 'package:android_intent_plus/android_intent.dart';
import 'package:url_launcher/url_launcher.dart';

abstract interface class EmailInboxLauncher {
  Future<void> open();
}

class PlatformEmailInboxLauncher implements EmailInboxLauncher {
  const PlatformEmailInboxLauncher();

  @override
  Future<void> open() async {
    if (Platform.isAndroid) {
      await const AndroidIntent(
        action: 'android.intent.action.MAIN',
        category: 'android.intent.category.APP_EMAIL',
      ).launch();
      return;
    }
    if (Platform.isIOS) {
      final bool launched = await launchUrl(Uri.parse('message://'));
      if (!launched) {
        throw StateError('Email application unavailable');
      }
      return;
    }
    throw UnsupportedError('Email inbox is not available on this platform');
  }
}
