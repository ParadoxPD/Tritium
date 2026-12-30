import 'package:app/core/number_format.dart';
import 'package:app/core/math/statistics.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/widgets/common.dart';
import 'package:app/widgets/themed_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Statistics of one variable, or of two with regression.
class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  final _x = TextEditingController();
  final _y = TextEditingController();
  final _frequency = TextEditingController();
  final _predictX = TextEditingController();
  final _xFocus = FocusNode();

  final List<Sample> _samples = [];
  bool _isTwoVariable = false;
  bool _useFrequency = false;
  RegressionType _regression = RegressionType.linear;
  String? _error;

  @override
  void dispose() {
    _x.dispose();
    _y.dispose();
    _frequency.dispose();
    _predictX.dispose();
    _xFocus.dispose();
    super.dispose();
  }

  void _add() {
    final x = parseNumber(_x.text);
    final y = _isTwoVariable ? parseNumber(_y.text) : 0.0;
    final frequency = _useFrequency && _frequency.text.trim().isNotEmpty
        ? int.tryParse(_frequency.text.trim())
        : 1;
    setState(() {
      _error = switch (null) {
        _ when x == null => 'Enter a number for x',
        _ when y == null => 'Enter a number for y',
        _ when frequency == null || frequency < 1 || frequency > 1000000000 =>
          'Frequency must be a whole number above 0',
        _ => null,
      };
      if (_error != null) return;
      _samples.add(Sample(x!, y: y!, frequency: frequency!));
      _x.clear();
      _y.clear();
      _frequency.clear();
    });
    _xFocus.requestFocus();
  }

  String _format(double? value) => value == null
      ? 'undefined'
      : formatNumber(
          value,
          context.read<AppSettingsService>().settings.numberFormat,
        );

  @override
  Widget build(BuildContext context) => ModePage(
    title: 'Statistics',
    actions: [
      if (_samples.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.delete_sweep),
          tooltip: 'Clear data',
          onPressed: () => setState(_samples.clear),
        ),
    ],
    child: TwoPane(first: _inputs(), second: _results()),
  );

  List<Widget> _inputs() => [
    ThemedCard(
      child: Gaps([
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('1-VAR')),
            ButtonSegment(value: true, label: Text('2-VAR')),
          ],
          selected: {_isTwoVariable},
          onSelectionChanged: (s) => setState(() {
            _isTwoVariable = s.first;
            _samples.clear(); // Points without a y would be meaningless.
            _error = null;
          }),
        ),
        SwitchListTile(
          title: const Text('Frequency'),
          contentPadding: EdgeInsets.zero,
          value: _useFrequency,
          onChanged: (on) => setState(() => _useFrequency = on),
        ),
        TextField(
          controller: _x,
          focusNode: _xFocus,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          decoration: const InputDecoration(labelText: 'x'),
          onSubmitted: (_) => _add(),
        ),
        if (_isTwoVariable)
          NumberField(controller: _y, label: 'y', onSubmitted: _add),
        if (_useFrequency)
          NumberField(
            controller: _frequency,
            label: 'Frequency of this value',
            hint: '1',
            onSubmitted: _add,
          ),
        FilledButton.icon(
          onPressed: _add,
          icon: const Icon(Icons.add),
          label: const Text('Add data'),
        ),
      ]),
    ),
    if (_error != null) ResultCard.error(_error!),
    if (_samples.isNotEmpty)
      SectionCard(
        title: 'Data (${_samples.length})',
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, s) in _samples.indexed)
              InputChip(
                label: Text(
                  [
                    if (_isTwoVariable)
                      '(${_format(s.x)}, ${_format(s.y)})'
                    else
                      _format(s.x),
                    if (s.frequency > 1) '× ${s.frequency}',
                  ].join(' '),
                ),
                onDeleted: () => setState(() => _samples.removeAt(i)),
              ),
          ],
        ),
      ),
  ];

  List<Widget> _results() {
    if (_samples.isEmpty) {
      return const [
        ThemedCard(child: Center(child: Text('Enter data to see results'))),
      ];
    }
    final x = Summary.of(_samples.map((s) => (s.x, s.frequency)))!;
    if (!_isTwoVariable) return [_summary('1-Variable Statistics', 'x', x)];
    final y = Summary.of(_samples.map((s) => (s.y, s.frequency)))!;
    final sumXY = _samples.fold(0.0, (t, s) => t + s.x * s.y * s.frequency);
    return [
      _regressionCard(sumXY),
      _summary('x Statistics', 'x', x),
      _summary('y Statistics', 'y', y),
    ];
  }

  Widget _summary(String title, String v, Summary s) => SectionCard(
    title: title,
    child: _rows({
      'n': _format(s.count.toDouble()),
      'Σ$v': _format(s.sum),
      'Σ$v²': _format(s.sumOfSquares),
      'Mean ($v̄)': _format(s.mean),
      'Population SD (σ$v)': _format(s.populationDeviation),
      'Sample SD (s$v)': _format(s.sampleDeviation),
      'Minimum': _format(s.minimum),
      'Q₁': _format(s.firstQuartile),
      'Median': _format(s.median),
      'Q₃': _format(s.thirdQuartile),
      'Maximum': _format(s.maximum),
    }),
  );

  Widget _regressionCard(double sumXY) {
    Regression? fit;
    String? problem;
    try {
      fit = Regression.fit(_regression, _samples);
    } on ArgumentError catch (e) {
      problem = '${e.message}';
    }
    final x = parseNumber(_predictX.text);
    return SectionCard(
      title: 'Regression',
      child: Gaps([
        DropdownButtonFormField<RegressionType>(
          initialValue: _regression,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Type'),
          items: [
            for (final type in RegressionType.values)
              DropdownMenuItem(
                value: type,
                child: Text('${type.label}: ${type.formula}'),
              ),
          ],
          onChanged: (type) => setState(() => _regression = type!),
        ),
        if (problem != null) Text(problem),
        if (fit != null) ...[
          _rows({
            for (final (i, c) in fit.coefficients.indexed) 'abc'[i]: _format(c),
            if (_regression != RegressionType.quadratic) 'r': _format(fit.r),
            'r²': _format(fit.rSquared),
            'Σxy': _format(sumXY),
          }),
          NumberField(
            controller: _predictX,
            label: 'Predict y at x =',
            onChanged: (_) => setState(() {}),
          ),
          if (x != null)
            Text(
              'y = ${switch (fit.predict(x)) {
                final y when y.isFinite => _format(y),
                _ => 'undefined',
              }}',
              style: const TextStyle(fontSize: 18),
            ),
        ],
      ]),
    );
  }

  Widget _rows(Map<String, String> rows) => Column(
    spacing: 8,
    children: [
      for (final MapEntry(:key, :value) in rows.entries)
        Row(
          spacing: 12,
          children: [
            Text(key),
            Expanded(
              child: SelectableText(
                value,
                textAlign: TextAlign.right,
                style: const TextStyle(fontFamily: 'monospace'),
              ),
            ),
          ],
        ),
    ],
  );
}
