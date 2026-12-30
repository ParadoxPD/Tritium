/// A lap: its own time and the total when it ended.
typedef Lap = ({Duration time, Duration split});

/// A stopwatch that records laps.
class LapStopwatch {
  final Stopwatch _watch;
  final List<Lap> _laps = [];

  /// Tests pass a [watch] they control.
  LapStopwatch([Stopwatch? watch]) : _watch = watch ?? Stopwatch();

  bool get isRunning => _watch.isRunning;

  Duration get elapsed => _watch.elapsed;

  /// Oldest first.
  List<Lap> get laps => List.unmodifiable(_laps);

  void toggle() => isRunning ? _watch.stop() : _watch.start();

  /// Ends the current lap. Does nothing before the first start.
  void lap() {
    final split = elapsed;
    if (split == Duration.zero) return;
    final previous = _laps.isEmpty ? Duration.zero : _laps.last.split;
    _laps.add((time: split - previous, split: split));
  }

  void reset() {
    _watch
      ..stop()
      ..reset();
    _laps.clear();
  }
}

/// Counts down from [total].
///
/// The remaining time comes from a stopwatch, not from counting timer ticks:
/// ticks arrive late or not at all while the app is busy.
class Countdown {
  final Stopwatch _watch;
  Duration _total;

  /// Tests pass a [watch] they control.
  Countdown(this._total, [Stopwatch? watch]) : _watch = watch ?? Stopwatch();

  Duration get total => _total;

  Duration get remaining {
    final left = _total - _watch.elapsed;
    return left.isNegative ? Duration.zero : left;
  }

  bool get isFinished => _total > Duration.zero && remaining == Duration.zero;

  bool get isRunning => _watch.isRunning && remaining > Duration.zero;

  /// Pauses or continues; a finished countdown starts again.
  void toggle() {
    if (isRunning) {
      _watch.stop();
      return;
    }
    if (isFinished) reset();
    if (_total > Duration.zero) _watch.start();
  }

  /// Stops and goes back to the start, which is [total] if given.
  void reset([Duration? total]) {
    _total = total ?? _total;
    _watch
      ..stop()
      ..reset();
  }
}

/// [time] as `mm:ss.t`, or `hh:mm:ss.t` from one hour on.
String formatTime(Duration time) {
  String two(int n) => '$n'.padLeft(2, '0');
  final minutesOn =
      '${two(time.inMinutes % 60)}:${two(time.inSeconds % 60)}'
      '.${time.inMilliseconds % 1000 ~/ 100}';
  return time.inHours > 0 ? '${two(time.inHours)}:$minutesOn' : minutesOn;
}
