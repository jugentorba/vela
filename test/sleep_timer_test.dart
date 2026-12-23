import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vela/core/sleep_timer.dart';

void main() {
  test('SleepTimerRunner counts down each second and fires onElapsed once at zero', () {
    fakeAsync((async) {
      final ticks = <int>[];
      var elapsed = 0;
      final runner = SleepTimerRunner(onTick: ticks.add, onElapsed: () => elapsed++);
      runner.start(const Duration(seconds: 3));
      expect(runner.active, isTrue);
      expect(runner.remainingSeconds, 3);
      expect(ticks, [3]);

      async.elapse(const Duration(seconds: 1));
      expect(runner.remainingSeconds, 2);
      expect(ticks, [3, 2]);

      async.elapse(const Duration(seconds: 2));
      expect(runner.remainingSeconds, 0);
      expect(ticks, [3, 2, 1, 0]);
      expect(elapsed, 1);
      expect(runner.active, isFalse);

      async.elapse(const Duration(seconds: 10));
      expect(elapsed, 1); // never fires twice
      expect(ticks, [3, 2, 1, 0]);
    });
  });

  test('SleepTimerRunner cancel stops the countdown; restart replaces the previous timer', () {
    fakeAsync((async) {
      final ticks = <int>[];
      var elapsed = 0;
      final runner = SleepTimerRunner(onTick: ticks.add, onElapsed: () => elapsed++);
      runner.start(const Duration(seconds: 5));
      async.elapse(const Duration(seconds: 2));
      expect(runner.remainingSeconds, 3);

      runner.start(const Duration(seconds: 2));
      expect(runner.remainingSeconds, 2);
      expect(runner.active, isTrue);

      async.elapse(const Duration(seconds: 1));
      expect(runner.remainingSeconds, 1);
      expect(elapsed, 0);

      runner.cancel();
      expect(runner.active, isFalse);
      expect(runner.remainingSeconds, 0);
      async.elapse(const Duration(seconds: 10));
      expect(elapsed, 0);

      // A zero/negative duration does nothing.
      runner.start(Duration.zero);
      expect(runner.active, isFalse);
      expect(runner.remainingSeconds, 0);
    });
  });
}
