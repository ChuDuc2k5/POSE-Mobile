import 'dart:convert';

import '../../../core/storage/secure_store.dart';
import '../models/session.dart';

class SessionStorage {
  const SessionStorage(this.store);

  static const String key = 'terava_session';
  final SecureStore store;

  Future<Session?> read() async {
    try {
      final String? raw = await store.read(key);
      if (raw == null) {
        return null;
      }
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const FormatException('Invalid stored session');
      }
      return Session.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      try {
        await store.delete(key);
      } catch (_) {}
      return null;
    }
  }

  Future<void> write(Session value) async {
    await store.write(key, jsonEncode(value.toJson()));
  }

  Future<void> clear() async {
    await store.delete(key);
  }
}
