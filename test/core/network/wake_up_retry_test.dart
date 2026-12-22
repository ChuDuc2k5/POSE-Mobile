import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/core/network/wake_up_retry.dart';

ApiException unavailable([int status = 503]) => ApiException(
  kind: ApiFailureKind.unavailable,
  message: 'down',
  status: status,
);

void main() {
  test('retries 502 then succeeds and calls waking once', () async {
    int attempts = 0;
    int waking = 0;
    final DateTime start = DateTime.utc(2026);
    DateTime now = start;
    final String result = await withWakeUp<String>(
      () async {
        attempts++;
        if (attempts == 1) throw unavailable(502);
        return 'ok';
      },
      onWaking: () => waking++,
      clock: () => now,
      delay: (Duration duration) async => now = now.add(duration),
      timer: (Duration duration, void Function() callback) =>
          Timer(duration, callback),
    );
    expect(result, 'ok');
    expect(attempts, 2);
    expect(waking, 1);
    expect(now.difference(start), const Duration(seconds: 2));
  });

  test('cancels the four-second watcher when the first try finishes', () async {
    int waking = 0;
    await withWakeUp<void>(() async {}, onWaking: () => waking++);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(waking, 0);
  });

  test('offline errors fail immediately and budget stops retries', () async {
    int attempts = 0;
    DateTime now = DateTime.utc(2026);
    final Future<void> offline = withWakeUp<void>(
      () async => throw const ApiException(
        kind: ApiFailureKind.network,
        message: 'offline',
      ),
    );
    await expectLater(offline, throwsA(isA<ApiException>()));

    await expectLater(
      withWakeUp<void>(
        () async {
          attempts++;
          throw unavailable();
        },
        clock: () => now,
        delay: (Duration duration) async => now = now.add(duration),
      ),
      throwsA(isA<ApiException>()),
    );
    expect(attempts, greaterThan(10));
    expect(now.difference(DateTime.utc(2026)), const Duration(seconds: 84));
  });
}
