import 'dart:convert';
import 'dart:math' as math;

import 'package:app/core/engine.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/core/math/linear_algebra.dart' as la;
import 'package:app/services/science_service.dart';
import 'package:app/tools/tool.dart';

final _service = ScienceService();

Tool _tool(
  String id,
  String name,
  List<ToolField> fields,
  Map<String, Object?> Function(ToolInput) compute,
) => Tool('advanced.$id', name, ToolCategory.science, fields, compute);

const _min32 = -0x80000000;
const _max32 = 0x7FFFFFFF;

/// Programming, engineering, chemistry, music and photography.
final scienceTools = [
  _tool(
    'bitwise',
    'Bitwise Operations (32-bit)',
    const [
      ToolField.whole('a', '42', min: _min32, max: _max32),
      ToolField.whole('b', '15', min: _min32, max: _max32),
      ToolField.whole('Shift bits', '2', min: 0, max: 31),
      ToolField.whole('Bit index (0–31)', '0', min: 0, max: 31),
    ],
    (i) {
      final (a, b, shift, bit) = (
        i.whole(0),
        i.whole(1),
        i.whole(2),
        i.whole(3),
      );
      final mask = 1 << bit;
      return {
        'a AND b': a & b,
        'a OR b': a | b,
        'a XOR b': a ^ b,
        'NOT a': ~a,
        // Bits shifted out of the 32 are lost, as in most languages.
        'a << shift': (a << shift).toSigned(32),
        'a >> shift': a >> shift,
        'Bit $bit of a': (a & mask) != 0 ? 1 : 0,
        'Set bit $bit': (a | mask).toSigned(32),
        'Clear bit $bit': (a & ~mask).toSigned(32),
        'Toggle bit $bit': (a ^ mask).toSigned(32),
        'a in binary': _unsigned(a, 2).padLeft(8, '0'),
        'b in binary': _unsigned(b, 2).padLeft(8, '0'),
        'a in hexadecimal': '0x${_unsigned(a, 16)}',
        'b in hexadecimal': '0x${_unsigned(b, 16)}',
      };
    },
  ),
  _tool(
    'boolean',
    'Truth Table',
    [
      ToolField.choice('Gate', [
        'AND',
        'OR',
        'XOR',
        'NAND',
        'NOR',
        'XNOR',
        'IMPLIES (A → B)',
      ]),
    ],
    (i) {
      bool gate(bool a, bool b) => switch (i.choice(0)) {
        0 => a && b,
        1 => a || b,
        2 => a != b,
        3 => !(a && b),
        4 => !(a || b),
        5 => a == b,
        _ => !a || b,
      };
      return {
        for (final a in [false, true])
          for (final b in [false, true])
            'A=${a ? 1 : 0}, B=${b ? 1 : 0}': gate(a, b) ? 1 : 0,
      };
    },
  ),
  _tool('unicode', 'ASCII & Unicode', const [ToolField.text('Text', 'Aé🙂')], (
    i,
  ) {
    final text = i.text(0);
    if (text.isEmpty) throw ArgumentError('Enter at least one character');
    final bytes = utf8.encode(text);
    final emojiNames = [
      for (final rune in text.runes)
        if (_emojiNames[rune] != null)
          '${String.fromCharCode(rune)} ${_emojiNames[rune]}',
    ];
    return {
      'Code points': [
        for (final rune in text.runes) 'U+${_hex(rune, 4)}',
      ].join(' '),
      'Decimal codes': text.runes.toList(),
      'UTF-8': [for (final byte in bytes) _hex(byte, 2)].join(' '),
      'Number of code points': text.runes.length,
      'UTF-8 bytes': bytes.length,
      if (emojiNames.isNotEmpty) 'Emoji names': emojiNames.join(', '),
    };
  }),
  _tool(
    'ohms_law',
    "Ohm's Law & RC Circuit",
    const [
      ToolField.number('Voltage (V)', '12'),
      ToolField.number('Resistance (Ω)', '1000'),
      ToolField.number('Capacitance (μF)', '10'),
    ],
    (i) {
      final (volts, ohms, farads) = (
        i.number(0),
        i.number(1),
        i.number(2) / 1e6,
      );
      final current = _service.current(volts: volts, ohms: ohms);
      return {
        'Current (A)': current,
        'Power (W)': volts * current,
        'RC time constant (ms)':
            _service.rcTimeConstant(ohms: ohms, farads: farads) * 1000,
        'RC cutoff frequency (Hz)': _service.rcCutoffFrequency(
          ohms: ohms,
          farads: farads,
        ),
      };
    },
  ),
  _tool(
    'mechanical',
    'Gear Ratio & Stress',
    const [
      ToolField.whole('Driver teeth', '20', min: 1, max: 10000),
      ToolField.whole('Driven teeth', '60', min: 1, max: 10000),
      ToolField.number('Force (N)', '5000'),
      ToolField.number('Cross-section area (mm²)', '25'),
    ],
    (i) {
      final ratio = _service.gearRatio(
        driverTeeth: i.whole(0),
        drivenTeeth: i.whole(1),
      );
      return {
        'Gear ratio (driven : driver)': ratio,
        'Output speed factor': 1 / ratio,
        'Output torque factor': ratio,
        'Stress (MPa)': _service.stress(
          newtons: i.number(2),
          squareMillimeters: i.number(3),
        ),
      };
    },
  ),
  _tool(
    'chemistry',
    'Molarity, pH & Ideal Gas',
    const [
      ToolField.number('Amount (mol)', '0.5'),
      ToolField.number('Volume (L)', '2'),
      ToolField.number('[H⁺] (mol/L)', '0.001'),
      ToolField.number('Temperature (K)', '298.15'),
    ],
    (i) {
      final (moles, liters) = (i.number(0), i.number(1));
      final ph = _service.ph(i.number(2));
      return {
        'Molarity (mol/L)': _service.molarity(moles: moles, liters: liters),
        'pH': ph,
        'pOH at 25 °C': 14 - ph,
        'Ideal gas pressure (atm)': _service.idealGasPressure(
          moles: moles,
          liters: liters,
          kelvin: i.number(3),
        ),
      };
    },
  ),
  _tool(
    'music',
    'Tempo, Notes & Intervals',
    const [
      ToolField.number('Tempo (BPM)', '120'),
      ToolField.whole('MIDI note (69 = A4)', '69', min: 0, max: 127),
      ToolField.whole('Interval (semitones)', '7', min: 0, max: 12),
    ],
    (i) {
      final beat = _service.beatMilliseconds(i.number(0));
      final (midi, semitones) = (i.whole(1), i.whole(2));
      return {
        'Quarter note (ms)': beat,
        'Eighth note (ms)': beat / 2,
        'Sixteenth note (ms)': beat / 4,
        'Note': _service.noteName(midi),
        'Frequency (Hz)': _service.noteFrequency(midi),
        'Interval': _service.intervalName(semitones),
        'Interval ratio': _service.semitoneRatio(semitones),
      };
    },
  ),
  _tool(
    'photography',
    'Depth of Field & Print Size',
    const [
      ToolField.whole('Width (px)', '6000', min: 1, max: 1000000),
      ToolField.whole('Height (px)', '4000', min: 1, max: 1000000),
      ToolField.number('Print DPI', '300'),
      ToolField.number('Focal length (mm)', '50'),
      ToolField.number('Aperture (f-number)', '2.8'),
      ToolField.number('Subject distance (m)', '3'),
    ],
    (i) {
      final (width, height, dpi) = (i.whole(0), i.whole(1), i.number(2));
      final sharp = _service.depthOfField(
        focalLengthMm: i.number(3),
        aperture: i.number(4),
        subjectMeters: i.number(5),
      );
      String inches(int pixels) =>
          _service.printInches(pixels, dpi).toStringAsFixed(1);
      return {
        'Megapixels': width * height / 1e6,
        'Print size (in)': '${inches(width)} × ${inches(height)}',
        'Hyperfocal distance (m)': sharp.hyperfocal,
        'Sharp from (m)': sharp.near,
        'Sharp to (m)': sharp.far ?? '∞',
        'Depth of field (m)': sharp.depth ?? '∞',
      };
    },
  ),
  _tool(
    'boolean_expr',
    'Boolean Expression & SOP',
    const [ToolField.text('Expression (A, B, C with & | ^ !)', '(A & B) | !C')],
    (i) {
      final expr = i.text(0).trim();
      if (expr.isEmpty) throw ArgumentError('Enter a boolean expression');
      final minterms = <int>[];
      final out = <String, Object?>{};
      for (var m = 0; m < 8; m++) {
        final a = (m & 4) != 0;
        final b = (m & 2) != 0;
        final c = (m & 1) != 0;
        final v = _evalBool(expr, {'A': a, 'B': b, 'C': c});
        out['A=${a ? 1 : 0} B=${b ? 1 : 0} C=${c ? 1 : 0}'] = v ? 1 : 0;
        if (v) minterms.add(m);
      }
      int cell(int m) => minterms.contains(m) ? 1 : 0;
      out['Karnaugh Map (A\\BC)'] =
          '      00  01  11  10\n'
          'A=0:   ${cell(0)}   ${cell(1)}   ${cell(3)}   ${cell(2)}\n'
          'A=1:   ${cell(4)}   ${cell(5)}   ${cell(7)}   ${cell(6)}';
      out['Simplified SOP'] = _simplifyBool3(minterms);
      out['Canonical SOP'] = minterms.isEmpty
          ? '0 (Contradiction)'
          : (minterms.length == 8
                ? '1 (Tautology)'
                : [
                    for (final m in minterms)
                      '${(m & 4) != 0 ? 'A' : '!A'}&'
                          '${(m & 2) != 0 ? 'B' : '!B'}&'
                          '${(m & 1) != 0 ? 'C' : '!C'}',
                  ].join(' | '));
      return out;
    },
  ),
  _tool(
    'resistor_rl_awg',
    'Resistor Color Code, RL & Wire Gauge',
    [
      ToolField.choice('Band 1', _resistorColors),
      ToolField.choice('Band 2', _resistorColors),
      ToolField.choice('Multiplier', [
        '×1 Ω (Black)',
        '×10 Ω (Brown)',
        '×100 Ω (Red)',
        '×1 kΩ (Orange)',
        '×10 kΩ (Yellow)',
        '×100 kΩ (Green)',
        '×1 MΩ (Blue)',
      ]),
      const ToolField.number('Inductance (mH)', '10'),
      const ToolField.number('RL Resistance (Ω)', '100'),
      const ToolField.whole('Wire gauge (AWG)', '18', min: 0, max: 40),
    ],
    (i) {
      final ohms = _service.resistorFromBands(
        i.choice(0),
        i.choice(1),
        i.choice(2),
      );
      final tauMs =
          _service.rlTimeConstant(
            henries: i.number(3) / 1000,
            ohms: i.number(4),
          ) *
          1000;
      final d = _service.awgDiameterMm(i.whole(5));
      final area = math.pi * d * d / 4;
      return {
        'Resistor (Ω)': ohms,
        'RL time constant (ms)': tauMs,
        'AWG ${i.whole(5)} diameter (mm)': d,
        'Cross-section (mm²)': area,
        'Copper resistance (Ω/km)': 17.24 / area,
      };
    },
  ),
  _tool(
    'mechanical_extra',
    'Belt Drive, Strain & Beam',
    const [
      ToolField.number('Driver pulley diameter (mm)', '100'),
      ToolField.number('Driven pulley diameter (mm)', '250'),
      ToolField.number('Change in length ΔL (mm)', '0.2'),
      ToolField.number('Original length L (mm)', '1000'),
      ToolField.number('Beam center load (N)', '2000'),
      ToolField.number('Beam span (m)', '4'),
    ],
    (i) {
      final beltRatio = i.number(1) / i.number(0);
      return {
        'Belt ratio': beltRatio,
        'Driven speed factor': 1 / beltRatio,
        'Axial strain': _service.strain(
          deltaLength: i.number(2),
          length: i.number(3),
        ),
        'Max beam bending moment (N·m)': _service.beamMaxMoment(
          forceN: i.number(4),
          spanM: i.number(5),
        ),
      };
    },
  ),
  _tool(
    'molar_mass',
    'Molar Mass',
    const [ToolField.text('Chemical formula', 'H2O')],
    (i) => {'Molar mass (g/mol)': _service.molarMass(i.text(0))},
  ),
  _tool(
    'chords',
    'Chord Builder',
    [
      ToolField.choice('Root', const [
        'C',
        'C#',
        'D',
        'D#',
        'E',
        'F',
        'F#',
        'G',
        'G#',
        'A',
        'A#',
        'B',
      ]),
      ToolField.choice('Quality', const [
        'Major',
        'Minor',
        'Diminished',
        'Augmented',
        'Major 7th',
        'Minor 7th',
        'Dominant 7th',
        'Sus2',
        'Sus4',
      ]),
    ],
    (i) {
      const patterns = [
        [0, 4, 7],
        [0, 3, 7],
        [0, 3, 6],
        [0, 4, 8],
        [0, 4, 7, 11],
        [0, 3, 7, 10],
        [0, 4, 7, 10],
        [0, 2, 7],
        [0, 5, 7],
      ];
      final notes = _service.chordNotes(i.choice(0), patterns[i.choice(1)]);
      return {'Notes': notes.join(' – ')};
    },
  ),
  _tool(
    'exposure',
    'Exposure & EV',
    const [
      ToolField.number('Aperture (f-number)', '2.8'),
      ToolField.number('Shutter speed (seconds)', '0.004'),
      ToolField.number('ISO', '100'),
    ],
    (i) => {
      'EV (at ISO 100)': _service.exposureValue(
        aperture: i.number(0),
        shutterSeconds: i.number(1),
        iso: i.number(2),
      ),
    },
  ),
  _tool(
    'calculus_limits',
    'Limits & Series Convergence',
    const [
      ToolField.text('f(x) for limit', 'sin(x)/x'),
      ToolField.number('x approaches', '0'),
      ToolField.text('Series term a(n)', '1/(2^n)'),
    ],
    (i) {
      final engine = EvaluationEngine();
      double? evalAt(String expr, String varName, double val) {
        final res = engine.evaluate(
          expr,
          EvalContext(variables: {varName: NumberValue(val)}),
          updateAns: false,
        );
        return switch (res) {
          EngineSuccess(value: NumberValue(:final value)) when value.isFinite =>
            value,
          _ => null,
        };
      }

      final a = i.number(1);
      final left = evalAt(i.text(0), 'x', a - 1e-6);
      final right = evalAt(i.text(0), 'x', a + 1e-6);
      final twoSided =
          left != null && right != null && (left - right).abs() < 1e-3
          ? (left + right) / 2
          : null;
      final a50 = evalAt(i.text(2), 'n', 50);
      final a51 = evalAt(i.text(2), 'n', 51);
      final ratio = (a50 != null && a51 != null && a50 != 0)
          ? (a51 / a50).abs()
          : null;
      final test = ratio == null
          ? 'Could not evaluate'
          : (ratio < 0.999
                ? 'Converges (ratio < 1)'
                : (ratio > 1.001
                      ? 'Diverges (ratio > 1)'
                      : 'Inconclusive (ratio ≈ 1)'));
      return {
        'Left limit': left ?? 'Undefined',
        'Right limit': right ?? 'Undefined',
        'Two-sided limit': twoSided ?? 'Does not exist',
        'Series ratio |a₅₁/a₅₀|': ratio ?? 'Undefined',
        'Ratio test': test,
      };
    },
  ),
  _tool(
    'lu_qr',
    'LU & QR Decomposition',
    const [ToolField.text('Square matrix (rows separated by ;)', '2, 1; 4, 3')],
    (i) {
      final rows = i
          .text(0)
          .split(';')
          .map((r) => r.trim())
          .where((r) => r.isNotEmpty)
          .map(
            (r) => r.split(',').map((c) => double.tryParse(c.trim())).toList(),
          )
          .toList();
      final n = rows.length;
      if (n == 0 || rows.any((r) => r.length != n || r.any((v) => v == null))) {
        throw ArgumentError('Enter a valid square matrix, e.g. 2, 1; 4, 3');
      }
      final a = [
        for (final r in rows) [for (final v in r) v!],
      ];
      final lu = la.luDecomposition(a);
      if (lu == null) {
        throw ArgumentError('Matrix is singular (cannot compute LU)');
      }
      // Classical Gram-Schmidt QR decomposition.
      final q = List.generate(n, (r) => List.filled(n, 0.0));
      final rm = List.generate(n, (r) => List.filled(n, 0.0));
      for (var j = 0; j < n; j++) {
        final v = [for (var r = 0; r < n; r++) a[r][j]];
        for (var k = 0; k < j; k++) {
          var dot = 0.0;
          for (var r = 0; r < n; r++) {
            dot += q[r][k] * a[r][j];
          }
          rm[k][j] = dot;
          for (var r = 0; r < n; r++) {
            v[r] -= dot * q[r][k];
          }
        }
        final norm = math.sqrt(v.fold(0.0, (s, x) => s + x * x));
        if (norm < 1e-12) throw ArgumentError('Matrix columns are dependent');
        rm[j][j] = norm;
        for (var r = 0; r < n; r++) {
          q[r][j] = v[r] / norm;
        }
      }
      String fmt(List<List<double>> m) => m
          .map((r) => '[${r.map((x) => x.toStringAsFixed(3)).join(', ')}]')
          .join('\n');
      return {
        'P (PA = LU)': fmt(lu.p),
        'L': fmt(lu.l),
        'U': fmt(lu.u),
        'Q': fmt(q),
        'R': fmt(rm),
      };
    },
  ),
];

/// Simplifies a 3-variable (A, B, C) boolean function given its true [minterms]
/// (`0..7`) into a minimal sum-of-products expression.
String _simplifyBool3(List<int> minterms) {
  if (minterms.isEmpty) return '0';
  if (minterms.length == 8) return '1';
  var current = <(int, int)>{for (final m in minterms) (m, 0)};
  final primes = <(int, int)>{};
  while (current.isNotEmpty) {
    final next = <(int, int)>{};
    final used = <(int, int)>{};
    final list = current.toList();
    for (var i = 0; i < list.length; i++) {
      for (var j = i + 1; j < list.length; j++) {
        final (b1, m1) = list[i];
        final (b2, m2) = list[j];
        if (m1 != m2) continue;
        final diff = b1 ^ b2;
        if (diff != 0 && (diff & (diff - 1)) == 0) {
          used
            ..add(list[i])
            ..add(list[j]);
          next.add((b1 & ~diff, m1 | diff));
        }
      }
    }
    for (final term in list) {
      if (!used.contains(term)) primes.add(term);
    }
    current = next;
  }
  bool covers((int, int) term, int m) => (m & ~term.$2) == term.$1;
  final uncovered = minterms.toSet();
  final chosen = <(int, int)>[];
  while (uncovered.isNotEmpty) {
    final best = primes.reduce((a, b) {
      final ca = uncovered.where((m) => covers(a, m)).length;
      final cb = uncovered.where((m) => covers(b, m)).length;
      return ca >= cb ? a : b;
    });
    chosen.add(best);
    uncovered.removeWhere((m) => covers(best, m));
  }
  String format((int, int) term) {
    const names = ['A', 'B', 'C'];
    final parts = <String>[];
    for (var bit = 0; bit < 3; bit++) {
      final flag = 1 << (2 - bit);
      if ((term.$2 & flag) != 0) continue;
      parts.add((term.$1 & flag) != 0 ? names[bit] : '!${names[bit]}');
    }
    return parts.join('&');
  }

  return chosen.map(format).join(' | ');
}

const _resistorColors = [
  '0 – Black',
  '1 – Brown',
  '2 – Red',
  '3 – Orange',
  '4 – Yellow',
  '5 – Green',
  '6 – Blue',
  '7 – Violet',
  '8 – Grey',
  '9 – White',
];

const _emojiNames = {
  0x1F642: 'Slightly Smiling Face',
  0x1F600: 'Grinning Face',
  0x2764: 'Red Heart',
  0x1F525: 'Fire',
  0x1F680: 'Rocket',
  0x2705: 'Check Mark Button',
  0x274C: 'Cross Mark',
  0x2B50: 'Star',
  0x1F389: 'Party Popper',
  0x1F44D: 'Thumbs Up',
};

/// Evaluates a simple boolean expression of A, B, C with `!`, `&`, `^`, `|`.
bool _evalBool(String raw, Map<String, bool> vars) {
  final s = raw.replaceAll(RegExp(r'\s+'), '').toUpperCase();
  var pos = 0;
  late bool Function() parseOr;

  bool parseUnary() {
    if (pos < s.length && (s[pos] == '!' || s[pos] == '~')) {
      pos++;
      return !parseUnary();
    }
    if (pos < s.length && s[pos] == '(') {
      pos++;
      final v = parseOr();
      if (pos >= s.length || s[pos] != ')') {
        throw ArgumentError('Missing closing parenthesis');
      }
      pos++;
      return v;
    }
    if (pos < s.length) {
      final ch = s[pos++];
      if (ch == '0') return false;
      if (ch == '1') return true;
      if (vars.containsKey(ch)) return vars[ch]!;
    }
    throw ArgumentError('Invalid boolean expression');
  }

  bool parseAnd() {
    var left = parseUnary();
    while (pos < s.length && s[pos] == '&') {
      pos++;
      final right = parseUnary();
      left = left && right;
    }
    return left;
  }

  bool parseXor() {
    var left = parseAnd();
    while (pos < s.length && s[pos] == '^') {
      pos++;
      final right = parseAnd();
      left = left != right;
    }
    return left;
  }

  parseOr = () {
    var left = parseXor();
    while (pos < s.length && s[pos] == '|') {
      pos++;
      final right = parseXor();
      left = left || right;
    }
    return left;
  };

  final value = parseOr();
  if (pos != s.length) throw ArgumentError('Unexpected character "${s[pos]}"');
  return value;
}

/// The 32 bits of [value] in [radix], without a sign.
String _unsigned(int value, int radix) =>
    value.toUnsigned(32).toRadixString(radix).toUpperCase();

String _hex(int value, int digits) =>
    value.toRadixString(16).toUpperCase().padLeft(digits, '0');
