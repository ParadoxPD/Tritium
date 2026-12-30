import 'dart:async';

import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/app_page.dart';
import 'package:app/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Stopwatch with lap/split times and a countdown timer.
class StopwatchTimerPage extends StatefulWidget {
  const StopwatchTimerPage({super.key});

  @override
  State<StopwatchTimerPage> createState() => _StopwatchTimerPageState();
}

class _StopwatchTimerPageState extends State<StopwatchTimerPage> {
  final Stopwatch _stopwatch = Stopwatch();
  final List<(Duration lap, Duration split)> _laps = [];
  Duration _lastSplit = Duration.zero;
  Timer? _ticker;

  final _minutes = TextEditingController(text: '5');
  final _seconds = TextEditingController(text: '0');
  Duration _remaining = const Duration(minutes: 5);
  bool _timerRunning = false;

  void _ensureTicker() {
    _ticker ??= Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;
      if (_timerRunning) {
        final next = _remaining - const Duration(milliseconds: 100);
        if (next <= Duration.zero) {
          _remaining = Duration.zero;
          _timerRunning = false;
        } else {
          _remaining = next;
        }
      }
      if (!_stopwatch.isRunning && !_timerRunning) {
        _ticker?.cancel();
        _ticker = null;
      }
      setState(() {});
    });
  }

  void _toggleStopwatch() {
    setState(() {
      if (_stopwatch.isRunning) {
        _stopwatch.stop();
      } else {
        _stopwatch.start();
        _ensureTicker();
      }
    });
  }

  void _recordLap() {
    if (!_stopwatch.isRunning && _stopwatch.elapsed == Duration.zero) return;
    setState(() {
      final split = _stopwatch.elapsed;
      final lap = split - _lastSplit;
      _lastSplit = split;
      _laps.insert(0, (lap, split));
    });
  }

  void _resetStopwatch() {
    setState(() {
      _stopwatch.stop();
      _stopwatch.reset();
      _laps.clear();
      _lastSplit = Duration.zero;
    });
  }

  void _applyTimerInput() {
    final m = int.tryParse(_minutes.text.trim()) ?? 0;
    final s = int.tryParse(_seconds.text.trim()) ?? 0;
    final total = Duration(minutes: m.clamp(0, 999), seconds: s.clamp(0, 59));
    setState(() {
      _timerRunning = false;
      _remaining = total;
    });
  }

  void _toggleTimer() {
    if (_remaining <= Duration.zero) _applyTimerInput();
    if (_remaining <= Duration.zero) return;
    setState(() {
      _timerRunning = !_timerRunning;
      if (_timerRunning) _ensureTicker();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _minutes.dispose();
    _seconds.dispose();
    super.dispose();
  }

  String _format(Duration d) {
    String two(int n) => '$n'.padLeft(2, '0');
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    final tenths = (d.inMilliseconds % 1000) ~/ 100;
    return h > 0
        ? '${two(h)}:${two(m)}:${two(s)}.$tenths'
        : '${two(m)}:${two(s)}.$tenths';
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    return AppPage(
      title: 'Stopwatch & Timer',
      child: TwoPane(
        first: [
          SectionCard(
            title: 'Stopwatch',
            child: Gaps([
              Center(
                child: Text(
                  _format(_stopwatch.elapsed),
                  key: const ValueKey('stopwatch display'),
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: theme.foreground,
                  ),
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton(
                    onPressed: _toggleStopwatch,
                    child: Text(_stopwatch.isRunning ? 'Pause' : 'Start'),
                  ),
                  OutlinedButton(
                    onPressed: _recordLap,
                    child: const Text('Lap'),
                  ),
                  OutlinedButton(
                    onPressed: _resetStopwatch,
                    child: const Text('Reset'),
                  ),
                ],
              ),
              if (_laps.isNotEmpty)
                Column(
                  children: [
                    for (var i = 0; i < _laps.length; i++)
                      ListTile(
                        dense: true,
                        title: Text('Lap ${_laps.length - i}'),
                        trailing: Text(
                          '${_format(_laps[i].$1)}  (split ${_format(_laps[i].$2)})',
                        ),
                      ),
                  ],
                ),
            ]),
          ),
        ],
        second: [
          SectionCard(
            title: 'Countdown Timer',
            child: Gaps([
              Center(
                child: Text(
                  _format(_remaining),
                  key: const ValueKey('timer display'),
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: _remaining == Duration.zero
                        ? theme.error
                        : theme.primary,
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: NumberField(
                      controller: _minutes,
                      label: 'Minutes',
                      onChanged: (_) => _applyTimerInput(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: NumberField(
                      controller: _seconds,
                      label: 'Seconds',
                      onChanged: (_) => _applyTimerInput(),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton(
                    onPressed: _toggleTimer,
                    child: Text(_timerRunning ? 'Pause timer' : 'Start timer'),
                  ),
                  OutlinedButton(
                    onPressed: _applyTimerInput,
                    child: const Text('Reset timer'),
                  ),
                ],
              ),
            ]),
          ),
        ],
      ),
    );
  }
}
