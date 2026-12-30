import 'dart:math' as math;

import 'package:app/services/geometry_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final s = GeometryService();
  Matcher near(num value) => closeTo(value, 1e-9 * (1 + value.abs()));
  const pi = math.pi;

  test('triangle kinds', () {
    expect(s.triangleKind(3, 4, 5), 'scalene, right');
    expect(s.triangleKind(2, 2, 2), 'equilateral, acute');
    expect(s.triangleKind(2, 2, 3), 'isosceles, obtuse');
    expect(s.triangleKind(3, 3, 3 * math.sqrt(2)), 'isosceles, right');
    expect(s.triangleKind(4, 5, 6), 'scalene, acute');
    expect(() => s.triangleKind(1, 1, 2), throwsArgumentError);
    expect(s.triangleKind(3, 4, 6), 'scalene, obtuse');
    expect(() => s.triangleKind(1, 2, 3), throwsArgumentError);
  });

  test('pyramids and prisms with other bases', () {
    expect(s.equilateralPyramidVolume(6, 4), near(12 * math.sqrt(3)));
    expect(
      s.equilateralPyramidSurfaceArea(6, 4),
      near(9 * math.sqrt(3) + 9 * math.sqrt(19)),
    );
    expect(s.hexagonalPrismVolume(2, 5), near(30 * math.sqrt(3)));
    expect(s.hexagonalPrismSurfaceArea(2, 5), near(12 * math.sqrt(3) + 60));
    expect(s.squareFrustumVolume(6, 3, 4), near(84));
    expect(s.squareFrustumVolume(5, 5, 2), near(50));
    expect(
      s.squareFrustumSurfaceArea(6, 3, 4),
      near(45 + 18 * math.sqrt(18.25)),
    );
    expect(() => s.squareFrustumVolume(-1, 3, 4), throwsArgumentError);
  });

  test('circle in general form', () {
    final (h, k, r) = s.circleFromGeneralForm(-2, 4, -4);
    expect((h, k, r), (1, -2, 3));
    expect(() => s.circleFromGeneralForm(0, 0, 0), throwsArgumentError);
    expect(() => s.circleFromGeneralForm(0, 0, 1), throwsArgumentError);
    expect(
      () => s.circleFromGeneralForm(double.infinity, 0, 0),
      throwsArgumentError,
    );
  });

  test('line and circle meet in none, one or two points', () {
    final two = s.lineCircleIntersections(1, -1, 0, 0, 0, 2);
    expect(two, hasLength(2));
    expect(two[0].$1, near(math.sqrt(2)));
    expect(two[0].$2, near(math.sqrt(2)));
    expect(two[1].$1, near(-math.sqrt(2)));

    final tangent = s.lineCircleIntersections(1, 0, -2, 0, 0, 2);
    expect(tangent, hasLength(1));
    expect(tangent.single.$1, near(2));
    expect(tangent.single.$2, near(0));

    expect(s.lineCircleIntersections(1, 0, -3, 0, 0, 2), isEmpty);
    // A tangent with rounding error still counts as one point.
    expect(
      s.lineCircleIntersections(1, 0, -2 * (1 + 1e-15), 0, 0, 2),
      hasLength(1),
    );
    expect(
      () => s.lineCircleIntersections(0, 0, 1, 0, 0, 1),
      throwsArgumentError,
    );
    expect(
      () => s.lineCircleIntersections(1, 0, 0, 0, 0, -1),
      throwsArgumentError,
    );
  });

  test('plane shapes', () {
    final cases = <String, (double, double)>{
      'circle area': (s.circleArea(2), 4 * pi),
      'circumference': (s.circleCircumference(2), 4 * pi),
      'arc': (s.circleArcLength(2, 90), pi),
      'sector': (s.circleSectorArea(2, 90), pi),
      'segment': (s.segmentArea(2, 180), 2 * pi),
      'heron': (s.triangleAreaHeron(3, 4, 5), 6),
      'flat triangle': (s.triangleAreaHeron(1, 2, 3), 0),
      'base height': (s.triangleAreaBaseHeight(4, 3), 6),
      'triangle perimeter': (s.trianglePerimeter(3, 4, 5), 12),
      'rectangle area': (s.rectangleArea(3, 4), 12),
      'rectangle perimeter': (s.rectanglePerimeter(3, 4), 14),
      'rectangle diagonal': (s.rectangleDiagonal(3, 4), 5),
      'parallelogram area': (s.parallelogramArea(3, 4), 12),
      'parallelogram perimeter': (s.parallelogramPerimeter(3, 4), 14),
      'trapezoid area': (s.trapezoidArea(2, 4, 3), 9),
      'trapezoid perimeter': (s.trapezoidPerimeter(1, 2, 3, 4), 10),
      'rhombus area': (s.rhombusAreaFromDiagonals(6, 8), 24),
      'rhombus perimeter': (s.rhombusPerimeter(5), 20),
      'polygon perimeter': (s.regularPolygonPerimeter(6, 2), 12),
      'square as polygon': (s.regularPolygonArea(4, 3), 9),
      'hexagon': (s.regularPolygonArea(6, 2), 6 * math.sqrt(3)),
      '1000-gon perimeter': (s.regularPolygonPerimeter(1000, 1), 1000),
      'ellipse area': (s.ellipseArea(3, 2), 6 * pi),
      'ellipse as circle': (s.ellipsePerimeterApprox(2, 2), 4 * pi),
      'empty ellipse': (s.ellipsePerimeterApprox(0, 0), 0),
      'annulus': (s.annulusArea(3, 2), 5 * pi),
      'no annulus': (s.annulusArea(3, 3), 0),
      'polygon from points': (
        s.polygonArea([(0, 0), (0, 3), (4, 3), (4, 0)]),
        12,
      ),
    };
    cases.forEach((name, c) => expect(c.$1, near(c.$2), reason: name));
  });

  test('solids', () {
    final cases = <String, (double, double)>{
      'cube volume': (s.cubeVolume(3), 27),
      'cube surface': (s.cubeSurfaceArea(3), 54),
      'cube diagonal': (s.cubeDiagonal(3), math.sqrt(27)),
      'cuboid volume': (s.cuboidVolume(1, 2, 3), 6),
      'cuboid surface': (s.cuboidSurfaceArea(1, 2, 3), 22),
      'cuboid diagonal': (s.cuboidDiagonal(1, 2, 2), 3),
      'sphere volume': (s.sphereVolume(3), 36 * pi),
      'sphere surface': (s.sphereSurfaceArea(3), 36 * pi),
      'cylinder volume': (s.cylinderVolume(2, 3), 12 * pi),
      'cylinder lateral': (s.cylinderLateralArea(2, 3), 12 * pi),
      'cylinder total': (s.cylinderTotalArea(2, 3), 20 * pi),
      'cone volume': (s.coneVolume(3, 4), 12 * pi),
      'cone slant': (s.coneSlantHeight(3, 4), 5),
      'cone surface': (s.coneSurfaceArea(3, 4), 24 * pi),
      'pyramid volume': (s.squarePyramidVolume(6, 4), 48),
      'pyramid surface': (s.squarePyramidSurfaceArea(6, 4), 96),
      'prism': (s.triangularPrismVolume(3, 4, 5), 30),
      'torus volume': (s.torusVolume(3, 1), 6 * pi * pi),
      'torus surface': (s.torusSurfaceArea(3, 1), 12 * pi * pi),
      'ellipsoid': (s.ellipsoidVolume(1, 2, 3), 8 * pi),
      'frustum as cylinder': (s.frustumConeVolume(2, 2, 3), 12 * pi),
      'frustum as cone': (s.frustumConeVolume(3, 0, 4), 12 * pi),
    };
    cases.forEach((name, c) => expect(c.$1, near(c.$2), reason: name));
  });

  test('triangles', () {
    final angles = s.triangleAnglesFromSides(3, 4, 5);
    expect(angles[2], near(90));
    expect(angles.reduce((a, b) => a + b), near(180));
    expect(s.isRightTriangle(5, 3, 4), isTrue);
    expect(s.isRightTriangle(3, 4, 5.001), isFalse);
    expect(s.isRightTriangle(3e-9, 4e-9, 5e-9), isTrue);
    expect(s.isRightTriangle(1e-6, 1e-6, 1e-6), isFalse);
    for (final (a, b, c) in [
      (1.0, 2.0, 4.0),
      (0.0, 1.0, 1.0),
      (-3.0, 4.0, 5.0),
    ]) {
      expect(() => s.trianglePerimeter(a, b, c), throwsArgumentError);
      expect(() => s.triangleAnglesFromSides(a, b, c), throwsArgumentError);
      expect(() => s.isRightTriangle(a, b, c), throwsArgumentError);
    }
    expect(() => s.triangleAreaHeron(1, 2, 4), throwsArgumentError);
  });

  test('invalid shapes are rejected', () {
    for (final call in <double Function()>[
      () => s.circleArea(-1),
      () => s.circleArea(double.nan),
      () => s.circleArcLength(1, 361),
      () => s.rectangleArea(1, -1),
      () => s.cuboidVolume(-1, -1, 1),
      () => s.sphereVolume(-1),
      () => s.annulusArea(1, 2),
      () => s.torusVolume(1, 2),
      () => s.regularPolygonPerimeter(2, 1),
      () => s.regularPolygonArea(2, 1),
      () => s.polygonArea([(0, 0), (1, 1)]),
    ]) {
      expect(call, throwsArgumentError);
    }
  });

  test('coordinates', () {
    expect(s.distance2D(0, 0, 3, 4), 5);
    expect(s.distance2D(0, 0, 3e200, 4e200), near(5e200));
    expect(s.distance3D(1, 1, 1, 2, 3, 3), 3);
    expect(s.midpoint2D(0, 0, 2, 4), (1, 2));
    expect(s.midpoint3D(0, 0, 0, 2, 4, 6), (1, 2, 3));
    expect(s.slope(0, 0, 2, 4), 2);
    expect(s.slope(0, 0, 1e-12, 1e-12), 1);
    expect(() => s.slope(1, 0, 1, 5), throwsArgumentError);
  });

  test('equations as text', () {
    expect(s.lineEquationSlopeIntercept(2, -3), 'y = 2x - 3');
    expect(s.lineEquationSlopeIntercept(1, 0), 'y = x');
    expect(s.lineEquationSlopeIntercept(-1, 0.5), 'y = -x + 0.5');
    expect(s.lineEquationSlopeIntercept(0, 4), 'y = 4');
    expect(s.lineEquationPointSlope(1, -2, 3), 'y + 2 = 3(x - 1)');
    expect(s.circleEquationCenterRadius(1, -2, 3), '(x - 1)^2 + (y + 2)^2 = 9');
    expect(() => s.circleEquationCenterRadius(0, 0, -1), throwsArgumentError);
  });

  test('lines', () {
    final (a, b, c) = s.lineStandardFromPoints(1, 2, 3, 6);
    expect(a * 1 + b * 2 + c, 0);
    expect(a * 3 + b * 6 + c, 0);
    expect(() => s.lineStandardFromPoints(1, 1, 1, 1), throwsArgumentError);
    expect(s.lineLineIntersection(1, 1, -3, 1, -1, -1), (2, 1));
    expect(s.lineLineIntersection(1, 1, 0, 2, 2, 5), isNull);
    expect(s.lineLineIntersection(1e-8, 0, -1e-8, 0, 1e-8, -1e-8), (1, 1));
  });
}
