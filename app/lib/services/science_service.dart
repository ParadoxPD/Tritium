import 'dart:math' as math;

import 'package:app/services/validation.dart';

/// Distances in meters between which a photo looks sharp.
class DepthOfField {
  final double hyperfocal;
  final double near;

  /// Null when everything up to the horizon is sharp.
  final double? far;

  const DepthOfField({
    required this.hyperfocal,
    required this.near,
    required this.far,
  });

  /// Null when it has no end.
  double? get depth => far == null ? null : far! - near;
}

/// Formulas from electronics, mechanics, chemistry, music and photography.
class ScienceService {
  /// Gas constant in L·atm/(mol·K).
  static const gasConstant = 0.082057366;

  /// Largest blur, in mm, that still looks sharp on a full-frame sensor.
  static const fullFrameBlur = 0.03;

  static const _notes = [
    'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B', //
  ];

  static const _intervals = [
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

  // --- Electronics ----------------------------------------------------------

  /// Current in amperes, by Ohm's law.
  double current({required double volts, required double ohms}) =>
      volts / positive(ohms, 'Resistance');

  /// Time constant of an RC circuit in seconds.
  double rcTimeConstant({required double ohms, required double farads}) =>
      positive(ohms, 'Resistance') * positive(farads, 'Capacitance');

  /// Frequency in Hz at which an RC filter halves the power.
  double rcCutoffFrequency({required double ohms, required double farads}) =>
      1 / (2 * math.pi * rcTimeConstant(ohms: ohms, farads: farads));

  /// Time constant of an RL circuit in seconds (`L / R`).
  double rlTimeConstant({required double henries, required double ohms}) =>
      positive(henries, 'Inductance') / positive(ohms, 'Resistance');

  /// Resistance in ohms from 4-band color indices (0..9, 0..9, multiplier -2..9).
  double resistorFromBands(int band1, int band2, int multiplierExp) =>
      (band1 * 10 + band2) * math.pow(10, multiplierExp).toDouble();

  /// Wire diameter in mm for American Wire Gauge [awg] (0..40).
  double awgDiameterMm(int awg) {
    inRange(awg, 0, 40, 'AWG');
    return 0.127 * math.pow(92, (36 - awg) / 39).toDouble();
  }

  // --- Mechanics ------------------------------------------------------------

  /// Turns of the driver per turn of the driven gear; also the torque gain.
  double gearRatio({required int driverTeeth, required int drivenTeeth}) =>
      positive(drivenTeeth, 'Driven teeth') /
      positive(driverTeeth, 'Driver teeth');

  /// Stress in MPa, which equals N/mm².
  double stress({required double newtons, required double squareMillimeters}) =>
      newtons / positive(squareMillimeters, 'Area');

  /// Axial strain (`ΔL / L`, dimensionless).
  double strain({required double deltaLength, required double length}) =>
      deltaLength / positive(length, 'Original length');

  /// Max bending moment (N·m) of a simply supported center-loaded beam.
  double beamMaxMoment({required double forceN, required double spanM}) =>
      forceN * positive(spanM, 'Span') / 4;

  // --- Chemistry ------------------------------------------------------------

  static const _atomicWeights = {
    'H': 1.008,
    'He': 4.0026,
    'Li': 6.94,
    'Be': 9.0122,
    'B': 10.81,
    'C': 12.011,
    'N': 14.007,
    'O': 15.999,
    'F': 18.998,
    'Ne': 20.180,
    'Na': 22.990,
    'Mg': 24.305,
    'Al': 26.982,
    'Si': 28.085,
    'P': 30.974,
    'S': 32.06,
    'Cl': 35.45,
    'Ar': 39.948,
    'K': 39.098,
    'Ca': 40.078,
    'Fe': 55.845,
    'Cu': 63.546,
    'Zn': 65.38,
    'Ag': 107.87,
    'I': 126.90,
    'Au': 196.97,
    'Hg': 200.59,
    'Pb': 207.2,
  };

  /// Molar mass in g/mol of a chemical formula such as `H2O` or `Ca(OH)2`.
  double molarMass(String formula) {
    final s = formula.trim();
    if (s.isEmpty) throw ArgumentError('Enter a chemical formula');
    var idx = 0;
    int parseCount() {
      final start = idx;
      while (idx < s.length && RegExp(r'[0-9]').hasMatch(s[idx])) {
        idx++;
      }
      return start == idx ? 1 : int.parse(s.substring(start, idx));
    }

    double parseGroup() {
      var mass = 0.0;
      while (idx < s.length) {
        final ch = s[idx];
        if (ch == ')') break;
        if (ch == '(') {
          idx++;
          final inner = parseGroup();
          if (idx >= s.length || s[idx] != ')') {
            throw ArgumentError('Unclosed parenthesis in formula');
          }
          idx++;
          mass += inner * parseCount();
        } else if (RegExp(r'[A-Z]').hasMatch(ch)) {
          final start = idx++;
          while (idx < s.length && RegExp(r'[a-z]').hasMatch(s[idx])) {
            idx++;
          }
          final elem = s.substring(start, idx);
          final w = _atomicWeights[elem];
          if (w == null) throw ArgumentError('Unknown element: $elem');
          mass += w * parseCount();
        } else {
          throw ArgumentError('Unexpected character "$ch" in formula');
        }
      }
      return mass;
    }

    final total = parseGroup();
    if (idx != s.length) throw ArgumentError('Unexpected ")" in formula');
    return total;
  }

  /// Concentration in mol/L.
  double molarity({required double moles, required double liters}) =>
      nonNegative(moles, 'Moles') / positive(liters, 'Volume');

  double ph(double hydrogenMolarity) =>
      -math.log(positive(hydrogenMolarity, '[H⁺]')) / math.ln10;

  /// Pressure in atm of an ideal gas.
  double idealGasPressure({
    required double moles,
    required double liters,
    required double kelvin,
  }) =>
      molarity(moles: moles, liters: liters) *
      gasConstant *
      positive(kelvin, 'Temperature');

  // --- Music ----------------------------------------------------------------

  /// Length of a quarter note in milliseconds.
  double beatMilliseconds(double bpm) => 60000 / positive(bpm, 'Tempo');

  /// Name of a MIDI note with its octave; 60 is `C4`.
  String noteName(int midi) {
    inRange(midi, 0, 127, 'MIDI note');
    return '${_notes[midi % 12]}${midi ~/ 12 - 1}';
  }

  /// Frequency in Hz with A4, MIDI note 69, tuned to 440 Hz.
  double noteFrequency(int midi) =>
      440 * semitoneRatio(inRange(midi, 0, 127, 'MIDI note') - 69);

  double semitoneRatio(int semitones) => math.pow(2, semitones / 12).toDouble();

  String intervalName(int semitones) =>
      _intervals[inRange(semitones, 0, 12, 'Interval')];

  /// Notes of a chord built on [rootIndex] (0 = C .. 11 = B) with [offsets].
  List<String> chordNotes(int rootIndex, List<int> offsets) => [
    for (final step in offsets) _notes[(rootIndex + step) % 12],
  ];

  // --- Photography ----------------------------------------------------------

  /// Exposure value at ISO 100 (`log2(N² / t) - log2(ISO / 100)`).
  double exposureValue({
    required double aperture,
    required double shutterSeconds,
    required double iso,
  }) {
    final n = positive(aperture, 'Aperture');
    final t = positive(shutterSeconds, 'Shutter speed');
    final s = positive(iso, 'ISO');
    return (math.log((n * n) / t) - math.log(s / 100)) / math.ln2;
  }

  /// Sharp zone of a full-frame camera focused at [subjectMeters].
  DepthOfField depthOfField({
    required double focalLengthMm,
    required double aperture,
    required double subjectMeters,
  }) {
    final focal = positive(focalLengthMm, 'Focal length');
    final subject = positive(subjectMeters, 'Subject distance') * 1000;
    if (subject <= focal) {
      throw ArgumentError('The subject must be farther than the focal length');
    }
    final hyperfocal =
        focal * focal / (positive(aperture, 'Aperture') * fullFrameBlur) +
        focal;
    final scaled = subject * (hyperfocal - focal);
    final near = scaled / (hyperfocal + subject - 2 * focal);
    final far = subject < hyperfocal ? scaled / (hyperfocal - subject) : null;
    if (![hyperfocal, near, far ?? 0].every((v) => v.isFinite)) {
      throw ArgumentError('The values are out of range');
    }
    return DepthOfField(
      hyperfocal: hyperfocal / 1000,
      near: near / 1000,
      far: far == null ? null : far / 1000,
    );
  }

  /// Length in inches of [pixels] printed at [dpi] dots per inch.
  double printInches(int pixels, double dpi) {
    final inches = pixels / positive(dpi, 'Print DPI');
    return inches.isFinite
        ? inches
        : throw ArgumentError('Print DPI is too small');
  }
}
