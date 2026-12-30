import 'dart:async';

import 'package:app/state/timing.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// A stopwatch with laps, and a countdown timer.
///
/// Both stop when the page is closed. The timer sounds only while the app is
/// open; it is not an alarm.
class StopwatchTimerPage extends StatefulWidget {
  const StopwatchTimerPage({super.key});

  @override
  State<StopwatchTimerPage> createState() => _StopwatchTimerPageState();
}

class _TimerEntry {
  final Countdown countdown;
  final TextEditingController minutes;
  final TextEditingController seconds;
  bool wasRunning = false;

  _TimerEntry({int initialMinutes = 5})
    : countdown = Countdown(Duration(minutes: initialMinutes)),
      minutes = TextEditingController(text: '$initialMinutes'),
      seconds = TextEditingController(text: '0');

  void dispose() {
    minutes.dispose();
    seconds.dispose();
  }
}

class _StopwatchTimerPageState extends State<StopwatchTimerPage> {
  static const _refreshInterval = Duration(milliseconds: 100);
  static const _maxTimers = 6;

  final _stopwatch = LapStopwatch();
  final List<_TimerEntry> _timers = [_TimerEntry()];

  /// Redraws the page while something runs; null otherwise.
  Timer? _ticker;

  @override
  void dispose() {
    _ticker?.cancel();
    for (final timer in _timers) {
      timer.dispose();
    }
    super.dispose();
  }

  /// Applies [change] and starts or stops the redrawing to match.
  void _update(VoidCallback change) {
    setState(change);
    var anyRunning = _stopwatch.isRunning;
    for (final timer in _timers) {
      timer.wasRunning = timer.countdown.isRunning;
      if (timer.wasRunning) anyRunning = true;
    }
    if (anyRunning) {
      _ticker ??= Timer.periodic(_refreshInterval, (_) => _onTick());
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  void _onTick() {
    if (_timers.any((t) => t.wasRunning && t.countdown.isFinished)) {
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.vibrate();
    }
    _update(() {});
  }

  void _resetCountdown(_TimerEntry timer) {
    int read(TextEditingController field, int max) =>
        (int.tryParse(field.text.trim()) ?? 0).clamp(0, max);
    _update(
      () => timer.countdown.reset(
        Duration(
          minutes: read(timer.minutes, 999),
          seconds: read(timer.seconds, 59),
        ),
      ),
    );
  }

  void _addTimer() {
    if (_timers.length >= _maxTimers) return;
    _update(() => _timers.add(_TimerEntry(initialMinutes: 1)));
  }

  void _removeTimer(int index) {
    final removed = _timers.removeAt(index);
    removed.dispose();
    _update(() {});
  }

  @override
  Widget build(BuildContext context) => ModePage(
    title: 'Stopwatch & Timer',
    child: TwoPane(
      first: [_stopwatchCard()],
      second: [
        for (var i = 0; i < _timers.length; i++) _countdownCard(i),
        if (_timers.length < _maxTimers)
          OutlinedButton.icon(
            onPressed: _addTimer,
            icon: const Icon(Icons.add),
            label: const Text('Add timer'),
          ),
      ],
    ),
  );

  Widget _stopwatchCard() {
    final laps = _stopwatch.laps;
    return SectionCard(
      title: 'Stopwatch',
      child: Gaps([
        _time(_stopwatch.elapsed, const ValueKey('stopwatch display')),
        _buttons([
          FilledButton(
            onPressed: () => _update(_stopwatch.toggle),
            child: Text(_stopwatch.isRunning ? 'Pause' : 'Start'),
          ),
          OutlinedButton(
            onPressed: () => _update(_stopwatch.lap),
            child: const Text('Lap'),
          ),
          OutlinedButton(
            onPressed: () => _update(_stopwatch.reset),
            child: const Text('Reset'),
          ),
        ]),
        for (final (i, lap) in laps.indexed.toList().reversed)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              Text('Lap ${i + 1}'),
              Text('${formatTime(lap.time)}  (total ${formatTime(lap.split)})'),
            ],
          ),
      ]),
    );
  }

  Widget _countdownCard(int index) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    final timer = _timers[index];
    final countdown = timer.countdown;
    final displayKey = index == 0
        ? const ValueKey('timer display')
        : ValueKey('timer display ${index + 1}');
    return SectionCard(
      title: _timers.length == 1
          ? 'Countdown Timer'
          : 'Countdown Timer ${index + 1}',
      child: Gaps([
        _time(
          countdown.remaining,
          displayKey,
          color: countdown.isFinished ? theme.error : theme.primary,
        ),
        if (countdown.isFinished)
          Semantics(
            liveRegion: true,
            child: const Text('Time is up', textAlign: TextAlign.center),
          ),
        Row(
          spacing: 12,
          children: [
            for (final (label, field) in [
              ('Minutes', timer.minutes),
              ('Seconds', timer.seconds),
            ])
              Expanded(
                child: NumberField(
                  controller: field,
                  label: label,
                  onChanged: (_) => _resetCountdown(timer),
                ),
              ),
          ],
        ),
        _buttons([
          FilledButton(
            onPressed: () => _update(countdown.toggle),
            child: Text(countdown.isRunning ? 'Pause timer' : 'Start timer'),
          ),
          OutlinedButton(
            onPressed: () => _resetCountdown(timer),
            child: const Text('Reset timer'),
          ),
          if (index > 0)
            OutlinedButton(
              onPressed: () => _removeTimer(index),
              child: const Text('Remove'),
            ),
        ]),
      ]),
    );
  }

  Widget _time(Duration time, Key key, {Color? color}) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      formatTime(time),
      key: key,
      style: TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.bold,
        // Digits of equal width keep the time from shaking.
        fontFeatures: const [FontFeature.tabularFigures()],
        color: color,
      ),
    ),
  );

  Widget _buttons(List<Widget> buttons) => Wrap(
    spacing: 8,
    runSpacing: 8,
    alignment: WrapAlignment.center,
    children: buttons,
  );
}
