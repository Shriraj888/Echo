import 'package:echo/core/clock.dart';

/// Deterministic fake clock + timer scheduler for unit testing time-dependent
/// session rules without waiting real seconds or minutes.
final class FakeClock implements Clock {
  FakeClock(DateTime initial) : _now = initial;

  DateTime _now;

  @override
  DateTime now() => _now;

  void advance(Duration delta) {
    _now = _now.add(delta);
  }
}

final class FakeTimerScheduler implements TimerScheduler {
  FakeTimerScheduler(this._clock);

  final FakeClock _clock;
  final List<_FakeTimer> _timers = <_FakeTimer>[];
  int _seq = 0;

  @override
  ScheduledTimer schedule(Duration delay, void Function() callback) {
    final timer = _FakeTimer(
      id: ++_seq,
      fireAt: _clock.now().add(delay),
      callback: callback,
    );
    _timers.add(timer);
    return timer;
  }

  @override
  ScheduledTimer periodic(Duration interval, void Function() callback) {
    final timer = _FakeTimer(
      id: ++_seq,
      fireAt: _clock.now().add(interval),
      interval: interval,
      callback: callback,
    );
    _timers.add(timer);
    return timer;
  }

  /// Advances the fake clock and fires all due timers in chronological order.
  Future<void> elapse(Duration delta) async {
    // Flush pending stream/microtask deliveries (e.g. broadcast StreamController
    // events emitted immediately before elapse) before scanning timers.
    await Future<void>.delayed(Duration.zero);

    final target = _clock.now().add(delta);
    while (true) {
      _FakeTimer? next;
      for (final timer in _timers) {
        if (!timer.isActive || timer.fireAt.isAfter(target)) continue;
        if (next == null ||
            timer.fireAt.isBefore(next.fireAt) ||
            (timer.fireAt.isAtSameMomentAs(next.fireAt) &&
                timer.id < next.id)) {
          next = timer;
        }
      }
      if (next == null) break;
      final diff = next.fireAt.difference(_clock.now());
      if (diff > Duration.zero) {
        _clock.advance(diff);
      }
      if (next.interval != null) {
        next.fireAt = next.fireAt.add(next.interval!);
      } else {
        next.isActive = false;
        _timers.remove(next);
      }
      next.callback();
      // Let microtasks/async listeners scheduled by callbacks settle.
      await Future<void>.delayed(Duration.zero);
    }

    final remaining = target.difference(_clock.now());
    if (remaining > Duration.zero) {
      _clock.advance(remaining);
    }
    await Future<void>.delayed(Duration.zero);
  }

  int get activeTimerCount => _timers.where((t) => t.isActive).length;
}

final class _FakeTimer implements ScheduledTimer {
  _FakeTimer({
    required this.id,
    required this.fireAt,
    required this.callback,
    this.interval,
  });

  final int id;
  DateTime fireAt;
  final Duration? interval;
  final void Function() callback;

  @override
  bool isActive = true;

  @override
  void cancel() {
    isActive = false;
  }
}
