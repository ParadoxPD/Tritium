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

class _StopwatchTimerPageState extends State<StopwatchTimerPage> {
  static const _refreshInterval = Duration(milliseconds: 100);

  final _stopwatch = LapStopwatch();
  final _countdown = Countdown(const Duration(minutes: 5));
  final _minutes = TextEditingController(text: '5');
  final _seconds = TextEditingController(text: '0');

  /// Redraws the page while something runs; null otherwise.
  Timer? _ticker;
  bool _wasCountingDown = false;

  @override
  void dispose() {
    _ticker?.cancel();
    _minutes.dispose();
    _seconds.dispose();
    super.dispose();
  }

  /// Applies [change] and starts or stops the redrawing to match.
  void _update(VoidCallback change) {
    setState(change);
    _wasCountingDown = _countdown.isRunning;
    if (_stopwatch.isRunning || _countdown.isRunning) {
      _ticker ??= Timer.periodic(_refreshInterval, (_) => _onTick());
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  void _onTick() {
    if (_wasCountingDown && _countdown.isFinished) {
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.vibrate();
    }
    _update(() {});
  }

  void _resetCountdown() {
    int read(TextEditingController field, int max) =>
        (int.tryParse(field.text.trim()) ?? 0).clamp(0, max);
    _update(
      () => _countdown.reset(
        Duration(minutes: read(_minutes, 999), seconds: read(_seconds, 59)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ModePage(
    title: 'Stopwatch & Timer',
    child: TwoPane(first: [_stopwatchCard()], second: [_countdownCard()]),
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

  Widget _countdownCard() {
    final theme = context.watch<ThemeProvider>().currentTheme;
    return SectionCard(
      title: 'Countdown Timer',
      child: Gaps([
        _time(
          _countdown.remaining,
          const ValueKey('timer display'),
          color: _countdown.isFinished ? theme.error : theme.primary,
        ),
        if (_countdown.isFinished)
          Semantics(
            liveRegion: true,
            child: const Text('Time is up', textAlign: TextAlign.center),
          ),
        Row(
          spacing: 12,
          children: [
            for (final (label, field) in [
              ('Minutes', _minutes),
              ('Seconds', _seconds),
            ])
              Expanded(
                child: NumberField(
                  controller: field,
                  label: label,
                  onChanged: (_) => _resetCountdown(),
                ),
              ),
          ],
        ),
        _buttons([
          FilledButton(
            onPressed: () => _update(_countdown.toggle),
            child: Text(_countdown.isRunning ? 'Pause timer' : 'Start timer'),
          ),
          OutlinedButton(
            onPressed: _resetCountdown,
            child: const Text('Reset timer'),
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
