import 'package:app/state/timing.dart';
import 'package:flutter_test/flutter_test.dart';

/// A stopwatch that moves only when the test says so.
class _ManualStopwatch extends Fake implements Stopwatch {
  @override
  Duration elapsed = Duration.zero;

  @override
  bool isRunning = false;

  @override
  void start() => isRunning = true;

  @override
  void stop() => isRunning = false;

  @override
  void reset() => elapsed = Duration.zero;

  void pass(int seconds) {
    if (isRunning) elapsed += Duration(seconds: seconds);
  }
}

void main() {
  const second = Duration(seconds: 1);

  test('the stopwatch measures laps and pauses', () {
    final time = _ManualStopwatch();
    final watch = LapStopwatch(time)..lap();
    expect(watch.laps, isEmpty, reason: 'not started');
    watch.toggle();
    time.pass(2);
    watch.lap();
    time.pass(3);
    watch
      ..lap()
      ..toggle();
    time.pass(9);
    expect(watch.isRunning, isFalse);
    expect(watch.elapsed, second * 5);
    expect(watch.laps, [
      (time: second * 2, split: second * 2),
      (time: second * 3, split: second * 5),
    ]);
    watch.reset();
    expect(watch.elapsed, Duration.zero);
    expect(watch.laps, isEmpty);
  });

  test('the countdown pauses, ends at zero and starts again', () {
    final time = _ManualStopwatch();
    final countdown = Countdown(second * 5, time)..toggle();
    time.pass(2);
    countdown.toggle();
    time.pass(9);
    expect(countdown.isRunning, isFalse);
    expect(countdown.remaining, second * 3);
    countdown.toggle();
    time.pass(60); // Late ticks do not matter.
    expect(countdown.remaining, Duration.zero);
    expect(countdown.isFinished, isTrue);
    expect(countdown.isRunning, isFalse);
    countdown.toggle();
    expect(countdown.isRunning, isTrue);
    expect(countdown.remaining, second * 5);
    countdown.reset(second * 9);
    expect(countdown.isRunning, isFalse);
    expect(countdown.total, second * 9);
    countdown
      ..reset(Duration.zero)
      ..toggle();
    expect(countdown.isRunning, isFalse, reason: 'nothing to count');
    expect(countdown.isFinished, isFalse);
  });

  test('formatTime', () {
    expect(formatTime(Duration.zero), '00:00.0');
    expect(
      formatTime(const Duration(seconds: 65, milliseconds: 990)),
      '01:05.9',
    );
    expect(formatTime(const Duration(hours: 2, minutes: 3)), '02:03:00.0');
  });
}
