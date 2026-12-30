import 'package:app/services/science_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final s = ScienceService();

  test('electronics', () {
    expect(s.current(volts: 12, ohms: 1000), 0.012);
    expect(s.rcTimeConstant(ohms: 1000, farads: 1e-5), closeTo(0.01, 1e-15));
    expect(
      s.rcCutoffFrequency(ohms: 1000, farads: 1e-5),
      closeTo(15.9155, 1e-4),
    );
    expect(() => s.current(volts: 1, ohms: 0), throwsArgumentError);
    expect(() => s.rcTimeConstant(ohms: 1, farads: -1), throwsArgumentError);
  });

  test('mechanics', () {
    expect(s.gearRatio(driverTeeth: 20, drivenTeeth: 60), 3);
    expect(s.stress(newtons: 5000, squareMillimeters: 25), 200);
    expect(
      () => s.stress(newtons: 1, squareMillimeters: 0),
      throwsArgumentError,
    );
  });

  test('chemistry', () {
    expect(s.molarity(moles: 0.5, liters: 2), 0.25);
    expect(s.ph(1e-7), closeTo(7, 1e-12));
    // One mole at 0 °C and 1 atm fills 22.414 L.
    expect(
      s.idealGasPressure(moles: 1, liters: 22.414, kelvin: 273.15),
      closeTo(1, 1e-4),
    );
    expect(() => s.ph(0), throwsArgumentError);
    expect(() => s.molarity(moles: -1, liters: 1), throwsArgumentError);
  });

  test('music', () {
    expect(s.beatMilliseconds(120), 500);
    expect([0, 60, 69, 127].map(s.noteName), ['C-1', 'C4', 'A4', 'G9']);
    expect(s.noteFrequency(69), 440);
    expect(s.noteFrequency(60), closeTo(261.6256, 1e-4));
    expect(s.semitoneRatio(12), 2);
    expect(s.intervalName(7), 'Perfect 5th');
    expect(() => s.noteName(128), throwsArgumentError);
    expect(() => s.intervalName(13), throwsArgumentError);
  });

  test('photography', () {
    final near = s.depthOfField(
      focalLengthMm: 50,
      aperture: 2.8,
      subjectMeters: 3,
    );
    expect(near.hyperfocal, closeTo(29.812, 1e-3));
    expect(near.near, closeTo(2.7295, 1e-3));
    expect(near.far, closeTo(3.3300, 1e-3));
    expect(near.depth, closeTo(near.far! - near.near, 1e-12));

    final landscape = s.depthOfField(
      focalLengthMm: 24,
      aperture: 11,
      subjectMeters: 5,
    );
    expect(landscape.far, isNull);
    expect(landscape.depth, isNull);

    expect(s.printInches(6000, 300), 20);
    expect(() => s.printInches(6000, 1e-320), throwsArgumentError);
    expect(
      () => s.depthOfField(focalLengthMm: 50, aperture: 2, subjectMeters: 0.05),
      throwsArgumentError,
    );
    expect(
      () => s.depthOfField(
        focalLengthMm: 1e200,
        aperture: 1,
        subjectMeters: 1e250,
      ),
      throwsArgumentError,
    );
  });
}
