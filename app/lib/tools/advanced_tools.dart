import 'dart:convert';
import 'dart:math' as math;

import 'package:app/tools/tool.dart';

Tool _tool(
  String id,
  String name,
  List<ToolField> fields,
  Map<String, Object?> Function(ToolInput) compute,
) => Tool('advanced.$id', name, ToolCategory.science, fields, compute);

const _noteNames = [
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
];

const _intervalNames = [
  'Unison',
  'Minor 2nd',
  'Major 2nd',
  'Minor 3rd',
  'Major 3rd',
  'Perfect 4th',
  'Tritone',
  'Perfect 5th',
  'Minor 6th',
  'Major 6th',
  'Minor 7th',
  'Major 7th',
  'Octave',
];

/// Programming, engineering, chemistry, music and photography tools.
final advancedTools = [
  _tool(
    'bitwise',
    'Bitwise Operations',
    const [
      ToolField.whole('a', '42', min: -2147483648, max: 2147483647),
      ToolField.whole('b', '15', min: -2147483648, max: 2147483647),
      ToolField.whole('Shift bits', '2', min: 0, max: 31),
    ],
    (i) {
      final (a, b, shift) = (i.whole(0), i.whole(1), i.whole(2));
      String bin(int n) => (n & 0xFFFFFFFF).toRadixString(2).padLeft(8, '0');
      String hex(int n) =>
          '0x${(n & 0xFFFFFFFF).toRadixString(16).toUpperCase()}';
      return {
        'a AND b': a & b,
        'a OR b': a | b,
        'a XOR b': a ^ b,
        'NOT a (~a)': ~a,
        'a << shift': a << shift,
        'a >> shift': a >> shift,
        'a (binary)': bin(a),
        'b (binary)': bin(b),
        'a (hex)': hex(a),
      };
    },
  ),
  _tool(
    'boolean',
    'Boolean Truth Table',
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
      bool eval(bool a, bool b) => switch (i.choice(0)) {
        0 => a && b,
        1 => a || b,
        2 => a != b,
        3 => !(a && b),
        4 => !(a || b),
        5 => a == b,
        _ => !a || b,
      };
      String bit(bool v) => v ? '1' : '0';
      return {
        'A=0, B=0': bit(eval(false, false)),
        'A=0, B=1': bit(eval(false, true)),
        'A=1, B=0': bit(eval(true, false)),
        'A=1, B=1': bit(eval(true, true)),
      };
    },
  ),
  _tool(
    'unicode',
    'ASCII & Unicode',
    const [ToolField.text('Text', 'Tritium')],
    (i) {
      final text = i.text(0);
      if (text.isEmpty) throw ArgumentError('Enter at least one character');
      final runes = text.runes.toList();
      final utf8Bytes = utf8.encode(text);
      return {
        'Code points': [
          for (final r in runes)
            'U+${r.toRadixString(16).toUpperCase().padLeft(4, '0')}',
        ].join(' '),
        'Decimal codes': runes.join(', '),
        'UTF-8 (hex)': [
          for (final b in utf8Bytes)
            b.toRadixString(16).toUpperCase().padLeft(2, '0'),
        ].join(' '),
        'Characters': runes.length,
        'UTF-8 bytes': utf8Bytes.length,
      };
    },
  ),
  _tool(
    'ohms_law',
    "Ohm's Law & RC Circuit",
    const [
      ToolField.number('Voltage (V)', '12'),
      ToolField.number('Resistance (Ω)', '1000'),
      ToolField.number('Capacitance (μF)', '10'),
    ],
    (i) {
      final (v, r, cUf) = (i.number(0), i.number(1), i.number(2));
      if (r <= 0) throw ArgumentError('Resistance must be positive');
      if (cUf <= 0) throw ArgumentError('Capacitance must be positive');
      final current = v / r;
      final power = v * current;
      final c = cUf * 1e-6;
      final tau = r * c;
      final cutoff = 1 / (2 * math.pi * tau);
      return {
        'Current (A)': current,
        'Power (W)': power,
        'RC time constant τ (ms)': tau * 1000,
        'RC cutoff frequency (Hz)': cutoff,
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
      final (driver, driven) = (i.whole(0), i.whole(1));
      final (force, area) = (i.number(2), i.number(3));
      if (area <= 0) throw ArgumentError('Area must be positive');
      final ratio = driven / driver;
      return {
        'Gear ratio (driven : driver)': ratio,
        'Output speed factor': 1 / ratio,
        'Output torque factor': ratio,
        'Stress (MPa)': force / area,
      };
    },
  ),
  _tool(
    'chemistry',
    'Molarity, pH & Ideal Gas',
    const [
      ToolField.number('Moles (mol)', '0.5'),
      ToolField.number('Volume (L)', '2'),
      ToolField.number('[H⁺] concentration (mol/L)', '0.001'),
      ToolField.number('Temperature (K)', '298.15'),
    ],
    (i) {
      final (n, vol, h, temp) = (
        i.number(0),
        i.number(1),
        i.number(2),
        i.number(3),
      );
      if (vol <= 0) throw ArgumentError('Volume must be positive');
      if (h <= 0) throw ArgumentError('[H⁺] must be positive');
      if (temp <= 0) throw ArgumentError('Temperature (K) must be positive');
      final ph = -math.log(h) / math.ln10;
      const rGas = 0.082057366; // L·atm/(mol·K)
      return {
        'Molarity (M)': n / vol,
        'pH': ph,
        'pOH': 14 - ph,
        'Ideal gas pressure (atm)': n * rGas * temp / vol,
      };
    },
  ),
  _tool(
    'music',
    'Music Theory (BPM & Notes)',
    const [
      ToolField.number('Tempo (BPM)', '120'),
      ToolField.whole('MIDI note (69 = A4)', '69', min: 0, max: 127),
      ToolField.whole('Interval (semitones)', '7', min: 0, max: 12),
    ],
    (i) {
      final (bpm, midi, semi) = (i.number(0), i.whole(1), i.whole(2));
      if (bpm <= 0) throw ArgumentError('BPM must be positive');
      final quarterMs = 60000 / bpm;
      final freq = 440 * math.pow(2, (midi - 69) / 12);
      final octave = (midi ~/ 12) - 1;
      final note = '${_noteNames[midi % 12]}$octave';
      final ratio = math.pow(2, semi / 12);
      return {
        'Quarter note (ms)': quarterMs,
        'Eighth note (ms)': quarterMs / 2,
        'Sixteenth note (ms)': quarterMs / 4,
        'Note': note,
        'Frequency (Hz)': freq.toDouble(),
        'Interval': _intervalNames[semi],
        'Interval ratio': ratio.toDouble(),
      };
    },
  ),
  _tool(
    'photography',
    'Photography & Depth of Field',
    const [
      ToolField.whole('Width (px)', '6000', min: 1, max: 1000000),
      ToolField.whole('Height (px)', '4000', min: 1, max: 1000000),
      ToolField.number('Print DPI', '300'),
      ToolField.number('Focal length (mm)', '50'),
      ToolField.number('Aperture (f-stop)', '2.8'),
      ToolField.number('Subject distance (m)', '3'),
    ],
    (i) {
      final (w, h) = (i.whole(0), i.whole(1));
      final (dpi, fMm, n, distM) = (
        i.number(2),
        i.number(3),
        i.number(4),
        i.number(5),
      );
      if (dpi <= 0) throw ArgumentError('DPI must be positive');
      if (fMm <= 0 || n <= 0 || distM <= 0) {
        throw ArgumentError('Focal length, aperture and distance must be > 0');
      }
      // Full-frame circle of confusion = 0.03 mm.
      const coc = 0.03;
      final hyperMm = (fMm * fMm) / (n * coc) + fMm;
      final sMm = distM * 1000;
      final denomNear = hyperMm + sMm - 2 * fMm;
      final nearMm = (sMm * (hyperMm - fMm)) / denomNear;
      final farMm = sMm >= hyperMm
          ? double.infinity
          : (sMm * (hyperMm - fMm)) / (hyperMm - sMm);
      if (!hyperMm.isFinite ||
          !nearMm.isFinite ||
          farMm.isNaN ||
          !(w / dpi).isFinite ||
          !(h / dpi).isFinite) {
        throw ArgumentError('Values are out of range');
      }
      final dofM = farMm.isInfinite ? double.infinity : (farMm - nearMm) / 1000;
      return {
        'Megapixels': (w * h) / 1e6,
        'Print size (in)':
            '${(w / dpi).toStringAsFixed(1)} × ${(h / dpi).toStringAsFixed(1)}',
        'Hyperfocal distance (m)': hyperMm / 1000,
        'Near focus (m)': nearMm / 1000,
        'Far focus (m)': farMm.isInfinite ? '∞' : farMm / 1000,
        'Depth of field (m)': dofM.isInfinite ? '∞' : dofM,
      };
    },
  ),
];
