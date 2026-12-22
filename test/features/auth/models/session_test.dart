import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/auth/models/role.dart';
import 'package:pose_mobile/features/auth/models/session.dart';
import 'package:pose_mobile/features/auth/services/pkce.dart';
import 'package:pose_mobile/features/auth/services/session_storage.dart';

import '../../../support/test_doubles.dart';

Map<String, dynamic> sessionJson({
  Object? accessToken = 'access-secret',
  Object? refreshToken = 'refresh-secret',
  Object? expiresIn = 3600,
  Object? user = const <String, String>{
    'id': '1',
    'email': 'user@example.com',
    'name': 'Minh',
  },
}) {
  return <String, dynamic>{
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'expiresIn': expiresIn,
    'role': 'User',
    'user': user,
  };
}

void main() {
  test('parses a valid session with UTC expiry and redacts tokens', () {
    final DateTime now = DateTime.utc(2026, 1, 1, 12);
    final session = Session.fromApi(sessionJson(), now: () => now);

    expect(session.user.email, 'user@example.com');
    expect(session.role, UserRole.user);
    expect(session.expiresAt, DateTime.utc(2026, 1, 1, 13));
    expect(session.toString(), isNot(contains('access-secret')));
    expect(session.toString(), isNot(contains('refresh-secret')));
  });

  test(
    'rejects empty or missing tokens, invalid expiry, and unknown roles',
    () {
      expect(
        () => Session.fromApi(
          sessionJson(accessToken: ''),
          now: () => DateTime.utc(2026),
        ),
        throwsFormatException,
      );
      expect(
        () => Session.fromApi(
          sessionJson(expiresIn: 0),
          now: () => DateTime.utc(2026),
        ),
        throwsFormatException,
      );
      expect(
        () => Session.fromApi(
          sessionJson(expiresIn: double.infinity),
          now: () => DateTime.utc(2026),
        ),
        throwsFormatException,
      );
      expect(
        () => Session.fromApi(
          sessionJson(user: 'not-a-map'),
          now: () => DateTime.utc(2026),
        ),
        throwsFormatException,
      );
      final Map<String, dynamic> unknownRole = sessionJson()
        ..['role'] = 'Admin';
      expect(
        () => Session.fromApi(unknownRole, now: () => DateTime.utc(2026)),
        throwsFormatException,
      );
    },
  );

  test('stores and restores a session, clearing corrupt JSON', () async {
    final MemorySecureStore store = MemorySecureStore();
    final SessionStorage storage = SessionStorage(store);
    final Session value = Session.fromApi(
      sessionJson(),
      now: () => DateTime.utc(2026),
    );

    await storage.write(value);
    expect((await storage.read())!.user.id, '1');
    store.values[SessionStorage.key] = '{broken';
    expect(await storage.read(), isNull);
    expect(store.values, isEmpty);
  });

  test('matches RFC 7636 and creates unique 43-character verifiers', () {
    expect(
      Pkce.challenge('dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk'),
      'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
    );
    final String first = Pkce.verifier();
    final String second = Pkce.verifier();
    expect(first, hasLength(43));
    expect(second, hasLength(43));
    expect(first, isNot(second));
  });
}
