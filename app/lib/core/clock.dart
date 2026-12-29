import 'dart:async';

/// Injectable clock and timer abstractions so time-dependent session logic
/// can be tested deterministically without real waiting.
abstract interface class Clock {
  DateTime now();
}

/// Production clock backed by the system wall clock.
final class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// Handle for cancelling a scheduled one-shot or periodic timer.
abstract interface class ScheduledTimer {
  bool get isActive;
  void cancel();
}

/// Scheduler abstraction used by session timers and debouncing.
abstract interface class TimerScheduler {
  ScheduledTimer schedule(Duration delay, void Function() callback);
  ScheduledTimer periodic(Duration interval, void Function() callback);
}

final class SystemTimerScheduler implements TimerScheduler {
  const SystemTimerScheduler();

  @override
  ScheduledTimer schedule(Duration delay, void Function() callback) {
    return _DartScheduledTimer(Timer(delay, callback));
  }

  @override
  ScheduledTimer periodic(Duration interval, void Function() callback) {
    return _DartScheduledTimer(Timer.periodic(interval, (_) => callback()));
  }
}

final class _DartScheduledTimer implements ScheduledTimer {
  _DartScheduledTimer(this._timer);

  final Timer _timer;

  @override
  bool get isActive => _timer.isActive;

  @override
  void cancel() => _timer.cancel();
}
