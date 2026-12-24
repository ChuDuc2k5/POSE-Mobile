import 'dart:io';

import 'package:android_intent_plus/android_intent.dart';
import 'package:url_launcher/url_launcher.dart';

import '../utils/calendar_event.dart';

/// Opens the phone's calendar with the visit filled in. The customer saves it
/// there, so the app needs no permission to read their calendar.
Future<bool> openCalendar(CalendarEvent event) async {
  if (Platform.isAndroid) {
    try {
      await AndroidIntent(
        action: 'android.intent.action.INSERT',
        data: 'content://com.android.calendar/events',
        arguments: <String, dynamic>{
          'title': event.title,
          'eventLocation': event.location,
          'description': event.notes,
          'beginTime': event.start.millisecondsSinceEpoch,
          'endTime': event.end.millisecondsSinceEpoch,
        },
      ).launch();
      return true;
    } catch (_) {
      // No calendar app: use the web page below.
    }
  }
  try {
    return await launchUrl(event.webUri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
