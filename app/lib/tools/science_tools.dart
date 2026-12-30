import 'dart:convert';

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
    ],
    (i) {
      final (a, b, shift) = (i.whole(0), i.whole(1), i.whole(2));
      return {
        'a AND b': a & b,
        'a OR b': a | b,
        'a XOR b': a ^ b,
        'NOT a': ~a,
        // Bits shifted out of the 32 are lost, as in most languages.
        'a << shift': (a << shift).toSigned(32),
        'a >> shift': a >> shift,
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
    return {
      'Code points': [
        for (final rune in text.runes) 'U+${_hex(rune, 4)}',
      ].join(' '),
      'Decimal codes': text.runes.toList(),
      'UTF-8': [for (final byte in bytes) _hex(byte, 2)].join(' '),
      'Number of code points': text.runes.length,
      'UTF-8 bytes': bytes.length,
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
];

/// The 32 bits of [value] in [radix], without a sign.
String _unsigned(int value, int radix) =>
    value.toUnsigned(32).toRadixString(radix).toUpperCase();

String _hex(int value, int digits) =>
    value.toRadixString(16).toUpperCase().padLeft(digits, '0');
