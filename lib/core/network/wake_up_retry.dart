import 'dart:async';

import 'api_exception.dart';

typedef WakeUpClock = DateTime Function();
typedef WakeUpDelay = Future<void> Function(Duration duration);
typedef WakeUpTimer = Timer Function(
  Duration duration,
  void Function() callback,
);

Future<T> withWakeUp<T>(
  Future<T> Function() run, {
  void Function()? onWaking,
  WakeUpClock clock = _now,
  WakeUpDelay delay = _delay,
  WakeUpTimer timer = _timer,
}) async {
  final DateTime startedAt = clock();
  bool wakingShown = false;
  Timer? watcher;

  void showWaking() {
    if (!wakingShown) {
      wakingShown = true;
      onWaking?.call();
    }
  }

  watcher = timer(const Duration(seconds: 4), showWaking);
  void cancelWatcher() {
    watcher?.cancel();
    watcher = null;
  }

  try {
    try {
      final T value = await run();
      cancelWatcher();
      return value;
    } on ApiException catch (exception) {
      cancelWatcher();
      if (!_retryable(exception)) {
        rethrow;
      }
      showWaking();
      Duration wait = const Duration(seconds: 2);
      while (true) {
        final Duration elapsed = clock().difference(startedAt);
        final Duration remaining = const Duration(seconds: 90) - elapsed;
        if (remaining <= Duration.zero || wait > remaining) {
          rethrow;
        }
        await delay(wait);
        try {
          return await run();
        } on ApiException catch (next) {
          if (!_retryable(next)) {
            rethrow;
          }
          if (clock().difference(startedAt) >= const Duration(seconds: 90)) {
            rethrow;
          }
          wait = Duration(seconds: (wait.inSeconds + 2).clamp(2, 8));
        }
      }
    }
  } finally {
    cancelWatcher();
  }
}

bool _retryable(ApiException exception) {
  return exception.timedOut ||
      exception.status == 502 ||
      exception.status == 503 ||
      exception.status == 504;
}

DateTime _now() => DateTime.now();

Future<void> _delay(Duration duration) => Future<void>.delayed(duration);

Timer _timer(Duration duration, void Function() callback) {
  return Timer(duration, callback);
}
