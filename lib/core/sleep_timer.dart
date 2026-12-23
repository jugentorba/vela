import 'dart:async';

/// Counts down a timed sleep timer in whole seconds and invokes [onElapsed]
/// once when it reaches zero. [cancel] stops it; a new [start] replaces any
/// previous timer.
class SleepTimerRunner {
  SleepTimerRunner({required this.onTick, required this.onElapsed});

  final void Function(int remainingSeconds) onTick;
  final void Function() onElapsed;

  Timer? _timer;
  int _remaining = 0;

  int get remainingSeconds => _remaining;
  bool get active => _timer != null;

  void start(Duration duration) {
    cancel();
    _remaining = duration.inSeconds;
    if (_remaining <= 0) return;
    onTick(_remaining);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remaining <= 0) return;
      _remaining--;
      if (_remaining <= 0) {
        timer.cancel();
        _timer = null;
        onTick(0);
        onElapsed();
      } else {
        onTick(_remaining);
      }
    });
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
    _remaining = 0;
  }

  void dispose() => cancel();
}
