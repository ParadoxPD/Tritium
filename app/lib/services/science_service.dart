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

  // --- Mechanics ------------------------------------------------------------

  /// Turns of the driver per turn of the driven gear; also the torque gain.
  double gearRatio({required int driverTeeth, required int drivenTeeth}) =>
      positive(drivenTeeth, 'Driven teeth') /
      positive(driverTeeth, 'Driver teeth');

  /// Stress in MPa, which equals N/mm².
  double stress({required double newtons, required double squareMillimeters}) =>
      newtons / positive(squareMillimeters, 'Area');

  // --- Chemistry ------------------------------------------------------------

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

  // --- Photography ----------------------------------------------------------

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
