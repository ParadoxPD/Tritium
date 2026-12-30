import 'dart:math' as math;

import 'package:app/core/engine/library/geometry_module.dart' show heronArea;
import 'package:app/core/math/real_math.dart';
import 'package:app/core/number_format.dart';
import 'package:app/services/validation.dart';

/// Plane, solid and coordinate geometry. Angles are in degrees.
class GeometryService {
  double circleArea(double radius) {
    _lengths([radius]);
    return math.pi * radius * radius;
  }

  double circleCircumference(double radius) {
    _lengths([radius]);
    return 2 * math.pi * radius;
  }

  double circleArcLength(double radius, double angleDegrees) {
    _lengths([radius]);
    _angle(angleDegrees);
    return 2 * math.pi * radius * (angleDegrees / 360.0);
  }

  double circleSectorArea(double radius, double angleDegrees) {
    _lengths([radius]);
    _angle(angleDegrees);
    return math.pi * radius * radius * (angleDegrees / 360.0);
  }

  double triangleAreaHeron(double a, double b, double c) {
    final area = heronArea(a, b, c);
    if (area.isNaN) throw ArgumentError('These sides cannot form a triangle');
    return area;
  }

  double triangleAreaBaseHeight(double base, double height) {
    _lengths([base, height]);
    return 0.5 * base * height;
  }

  double trianglePerimeter(double a, double b, double c) {
    _checkTriangle(a, b, c);
    return a + b + c;
  }

  /// Angles opposite sides [a], [b] and [c].
  List<double> triangleAnglesFromSides(double a, double b, double c) {
    _checkTriangle(a, b, c);
    final alpha = _clampedAcos((b * b + c * c - a * a) / (2 * b * c));
    final beta = _clampedAcos((a * a + c * c - b * b) / (2 * a * c));
    return [alpha, beta, 180.0 - alpha - beta];
  }

  /// Names the triangle by its sides and by its largest angle, such as
  /// "isosceles, obtuse". Sides within 1e-9 of each other count as equal.
  String triangleKind(double a, double b, double c) {
    _checkTriangle(a, b, c);
    final [x, y, z] = [a, b, c]..sort();
    // A flat triangle, such as 1, 2, 3, is not a triangle at all.
    if (x + y <= z * (1 + 1e-12)) {
      throw ArgumentError('These sides cannot form a triangle');
    }
    bool same(double x, double y) => (x - y).abs() <= 1e-9 * math.max(x, y);
    final sides = same(a, b) && same(b, c)
        ? 'equilateral'
        : (same(a, b) || same(b, c) || same(a, c))
        ? 'isosceles'
        : 'scalene';
    // The sign of z² - x² - y² is the sign of the largest angle minus 90°.
    final difference = z * z - x * x - y * y;
    final angle = difference.abs() <= 1e-9 * z * z
        ? 'right'
        : difference > 0
        ? 'obtuse'
        : 'acute';
    return '$sides, $angle';
  }

  bool isRightTriangle(double a, double b, double c) {
    _checkTriangle(a, b, c);
    final [x, y, z] = [a, b, c]..sort();
    // Relative, so the answer does not depend on the unit of length.
    return (hypot([x, y]) - z).abs() <= 1e-9 * z;
  }

  double rectangleArea(double length, double width) {
    _lengths([length, width]);
    return length * width;
  }

  double rectanglePerimeter(double length, double width) {
    _lengths([length, width]);
    return 2 * (length + width);
  }

  double rectangleDiagonal(double length, double width) {
    _lengths([length, width]);
    return math.sqrt(length * length + width * width);
  }

  double parallelogramArea(double base, double height) {
    _lengths([base, height]);
    return base * height;
  }

  double parallelogramPerimeter(double a, double b) {
    _lengths([a, b]);
    return 2 * (a + b);
  }

  double trapezoidArea(double a, double b, double height) {
    _lengths([a, b, height]);
    return 0.5 * (a + b) * height;
  }

  double trapezoidPerimeter(double a, double b, double c, double d) {
    _lengths([a, b, c, d]);
    return a + b + c + d;
  }

  double rhombusAreaFromDiagonals(double d1, double d2) {
    _lengths([d1, d2]);
    return 0.5 * d1 * d2;
  }

  double rhombusPerimeter(double side) {
    _lengths([side]);
    return 4 * side;
  }

  double regularPolygonPerimeter(int sides, double sideLength) {
    _lengths([sideLength]);
    _validatePolygonSides(sides);
    return sides * sideLength;
  }

  double regularPolygonArea(int sides, double sideLength) {
    _lengths([sideLength]);
    _validatePolygonSides(sides);
    return (sides * sideLength * sideLength) / (4 * math.tan(math.pi / sides));
  }

  double ellipseArea(double majorRadius, double minorRadius) {
    _lengths([majorRadius, minorRadius]);
    return math.pi * majorRadius * minorRadius;
  }

  /// Ramanujan's second approximation.
  double ellipsePerimeterApprox(double majorRadius, double minorRadius) {
    _lengths([majorRadius, minorRadius]);
    final sum = majorRadius + minorRadius;
    if (sum == 0) return 0;
    final h = math.pow((majorRadius - minorRadius) / sum, 2);
    return math.pi * sum * (1 + 3 * h / (10 + math.sqrt(4 - 3 * h)));
  }

  double annulusArea(double outerRadius, double innerRadius) {
    _lengths([outerRadius, innerRadius]);
    if (outerRadius < innerRadius) {
      throw ArgumentError('Outer radius must be >= inner radius');
    }
    return math.pi * (outerRadius * outerRadius - innerRadius * innerRadius);
  }

  double segmentArea(double radius, double angleDegrees) {
    _lengths([radius]);
    _angle(angleDegrees);
    final theta = _toRadians(angleDegrees);
    return 0.5 * radius * radius * (theta - math.sin(theta));
  }

  double cubeVolume(double side) {
    _lengths([side]);
    return math.pow(side, 3).toDouble();
  }

  double cubeSurfaceArea(double side) {
    _lengths([side]);
    return 6 * side * side;
  }

  double cubeDiagonal(double side) {
    _lengths([side]);
    return side * math.sqrt(3);
  }

  double cuboidVolume(double l, double w, double h) {
    _lengths([l, w, h]);
    return l * w * h;
  }

  double cuboidSurfaceArea(double l, double w, double h) {
    _lengths([l, w, h]);
    return 2 * (l * w + w * h + l * h);
  }

  double cuboidDiagonal(double l, double w, double h) {
    _lengths([l, w, h]);
    return math.sqrt(l * l + w * w + h * h);
  }

  double sphereVolume(double radius) {
    _lengths([radius]);
    return (4 / 3) * math.pi * math.pow(radius, 3);
  }

  double sphereSurfaceArea(double radius) {
    _lengths([radius]);
    return 4 * math.pi * radius * radius;
  }

  double cylinderVolume(double radius, double height) {
    _lengths([radius, height]);
    return math.pi * radius * radius * height;
  }

  double cylinderLateralArea(double radius, double height) {
    _lengths([radius, height]);
    return 2 * math.pi * radius * height;
  }

  double cylinderTotalArea(double radius, double height) {
    _lengths([radius, height]);
    return cylinderLateralArea(radius, height) + 2 * math.pi * radius * radius;
  }

  double coneVolume(double radius, double height) {
    _lengths([radius, height]);
    return (1 / 3) * math.pi * radius * radius * height;
  }

  double coneSlantHeight(double radius, double height) {
    _lengths([radius, height]);
    return math.sqrt(radius * radius + height * height);
  }

  double coneSurfaceArea(double radius, double height) {
    _lengths([radius, height]);
    final slant = coneSlantHeight(radius, height);
    return math.pi * radius * (radius + slant);
  }

  double squarePyramidVolume(double baseSide, double height) {
    _lengths([baseSide, height]);
    return (1 / 3) * baseSide * baseSide * height;
  }

  double squarePyramidSurfaceArea(double baseSide, double height) {
    _lengths([baseSide, height]);
    final slant = math.sqrt(math.pow(baseSide / 2, 2) + height * height);
    return baseSide * baseSide + 2 * baseSide * slant;
  }

  double triangularPrismVolume(
    double triangleBase,
    double triangleHeight,
    double prismLength,
  ) {
    _lengths([triangleBase, triangleHeight, prismLength]);
    return 0.5 * triangleBase * triangleHeight * prismLength;
  }

  /// Volume of a prism whose base is any triangle with sides [a], [b], [c].
  double triangularPrismVolumeFromSides(
    double a,
    double b,
    double c,
    double length,
  ) {
    positive(length, 'Length');
    return triangleAreaHeron(a, b, c) * length;
  }

  /// Total surface area of a prism whose base is a triangle with sides
  /// [a], [b], [c] and [length].
  double triangularPrismSurfaceArea(
    double a,
    double b,
    double c,
    double length,
  ) {
    positive(length, 'Length');
    return 2 * triangleAreaHeron(a, b, c) + (a + b + c) * length;
  }

  /// Volume of a pyramid whose base is any triangle with sides [a], [b], [c].
  double triangularPyramidVolume(double a, double b, double c, double height) {
    positive(height, 'Height');
    return triangleAreaHeron(a, b, c) * height / 3;
  }

  /// A pyramid whose base is an equilateral triangle; the apex is above the
  /// centre of the base.
  double equilateralPyramidVolume(double baseSide, double height) {
    _lengths([baseSide, height]);
    return (1 / 3) * (math.sqrt(3) / 4) * baseSide * baseSide * height;
  }

  double equilateralPyramidSurfaceArea(double baseSide, double height) {
    _lengths([baseSide, height]);
    final base = (math.sqrt(3) / 4) * baseSide * baseSide;
    // The distance from the centre of the base to its edges is the inradius.
    final inradius = baseSide / (2 * math.sqrt(3));
    final slant = math.sqrt(height * height + inradius * inradius);
    return base + 3 * 0.5 * baseSide * slant;
  }

  /// A prism whose base is a regular hexagon with side [side].
  double hexagonalPrismVolume(double side, double length) {
    _lengths([side, length]);
    return _hexagonArea(side) * length;
  }

  double hexagonalPrismSurfaceArea(double side, double length) {
    _lengths([side, length]);
    return 2 * _hexagonArea(side) + 6 * side * length;
  }

  double _hexagonArea(double side) => (3 * math.sqrt(3) / 2) * side * side;

  double torusVolume(double majorRadius, double minorRadius) {
    _checkTorus(majorRadius, minorRadius);
    return 2 * math.pi * math.pi * majorRadius * minorRadius * minorRadius;
  }

  double torusSurfaceArea(double majorRadius, double minorRadius) {
    _checkTorus(majorRadius, minorRadius);
    return 4 * math.pi * math.pi * majorRadius * minorRadius;
  }

  double ellipsoidVolume(double a, double b, double c) {
    _lengths([a, b, c]);
    return (4 / 3) * math.pi * a * b * c;
  }

  double frustumConeVolume(double radius1, double radius2, double height) {
    _lengths([radius1, radius2, height]);
    return (1 / 3) *
        math.pi *
        height *
        (radius1 * radius1 + radius1 * radius2 + radius2 * radius2);
  }

  /// A frustum of a square pyramid: a square base of side [bottom] and a
  /// square top of side [top], [height] apart.
  double squareFrustumVolume(double bottom, double top, double height) {
    _lengths([bottom, top, height]);
    return (height / 3) * (bottom * bottom + bottom * top + top * top);
  }

  double squareFrustumSurfaceArea(double bottom, double top, double height) {
    _lengths([bottom, top, height]);
    final slant = math.sqrt(height * height + math.pow((bottom - top) / 2, 2));
    return bottom * bottom + top * top + 2 * (bottom + top) * slant;
  }

  /// Centre and radius of the circle `x² + y² + dx + ey + f = 0`.
  (double, double, double) circleFromGeneralForm(double d, double e, double f) {
    final radiusSquared = (d * d + e * e) / 4 - f;
    if (!radiusSquared.isFinite) {
      throw ArgumentError('The coefficients must be finite numbers');
    }
    if (radiusSquared <= 0) {
      throw ArgumentError('No circle has this equation');
    }
    return (-d / 2, -e / 2, math.sqrt(radiusSquared));
  }

  /// Points where the line `ax + by + c = 0` meets the circle with centre
  /// (h, k) and radius [r]: none, one (a tangent) or two.
  List<(double, double)> lineCircleIntersections(
    double a,
    double b,
    double c,
    double h,
    double k,
    double r,
  ) {
    nonNegative(r, 'Radius');
    final norm = a * a + b * b;
    if (norm == 0) throw ArgumentError('a and b must not both be 0');
    // The foot of the perpendicular from the centre to the line.
    final offset = a * h + b * k + c;
    final foot = (h - a * offset / norm, k - b * offset / norm);
    final halfChordSquared = r * r - offset * offset / norm;
    // Rounding can leave a tangent slightly inside or outside the circle.
    if (halfChordSquared.abs() <= 1e-12 * r * r) return [foot];
    if (halfChordSquared < 0) return const [];
    final half = math.sqrt(halfChordSquared / norm);
    final (dx, dy) = (-b * half, a * half);
    return [(foot.$1 + dx, foot.$2 + dy), (foot.$1 - dx, foot.$2 - dy)];
  }

  double distance2D(double x1, double y1, double x2, double y2) =>
      hypot([x2 - x1, y2 - y1]);

  double distance3D(
    double x1,
    double y1,
    double z1,
    double x2,
    double y2,
    double z2,
  ) {
    final dx = x2 - x1;
    final dy = y2 - y1;
    final dz = z2 - z1;
    return hypot([dx, dy, dz]);
  }

  (double, double) midpoint2D(double x1, double y1, double x2, double y2) {
    return ((x1 + x2) / 2.0, (y1 + y2) / 2.0);
  }

  (double, double, double) midpoint3D(
    double x1,
    double y1,
    double z1,
    double x2,
    double y2,
    double z2,
  ) {
    return ((x1 + x2) / 2.0, (y1 + y2) / 2.0, (z1 + z2) / 2.0);
  }

  double slope(double x1, double y1, double x2, double y2) {
    if (x1 == x2) throw ArgumentError('Slope is undefined for vertical lines');
    return (y2 - y1) / (x2 - x1);
  }

  String lineEquationSlopeIntercept(double m, double b) {
    if (m == 0) return 'y = ${formatNumber(b)}';
    final slope = switch (m) {
      1 => '',
      -1 => '-',
      _ => formatNumber(m),
    };
    return 'y = ${slope}x${b == 0 ? '' : _signed(b)}';
  }

  String lineEquationPointSlope(double x0, double y0, double m) =>
      'y${_signed(-y0)} = ${formatNumber(m)}(x${_signed(-x0)})';

  /// Coefficients of `ax + by + c = 0` through two different points.
  (double, double, double) lineStandardFromPoints(
    double x1,
    double y1,
    double x2,
    double y2,
  ) {
    if (x1 == x2 && y1 == y2) throw ArgumentError('The points must differ');
    return (y1 - y2, x2 - x1, x1 * y2 - x2 * y1);
  }

  String circleEquationCenterRadius(double h, double k, double r) =>
      '(x${_signed(-h)})^2 + (y${_signed(-k)})^2 = '
      '${formatNumber(nonNegative(r, 'Radius') * r)}';

  /// [v] as a term to append: `' + 3'` or `' - 3'`.
  static String _signed(double v) =>
      ' ${v < 0 ? '-' : '+'} ${formatNumber(v.abs())}';

  /// Meeting point of `a1x + b1y + c1 = 0` and `a2x + b2y + c2 = 0`, or
  /// null when the lines are parallel.
  (double, double)? lineLineIntersection(
    double a1,
    double b1,
    double c1,
    double a2,
    double b2,
    double c2,
  ) {
    final det = a1 * b2 - a2 * b1;
    // Relative, so scaling an equation does not change the answer.
    if (det.abs() <= 1e-12 * ((a1 * b2).abs() + (a2 * b1).abs())) {
      return null;
    }
    final x = (b1 * c2 - b2 * c1) / det;
    final y = (c1 * a2 - c2 * a1) / det;
    return (x, y);
  }

  double polygonArea(List<(double, double)> vertices) {
    if (vertices.length < 3) {
      throw ArgumentError('Polygon must have at least 3 vertices');
    }
    double sum = 0;
    for (int i = 0; i < vertices.length; i++) {
      final current = vertices[i];
      final next = vertices[(i + 1) % vertices.length];
      sum += current.$1 * next.$2 - current.$2 * next.$1;
    }
    return sum.abs() / 2.0;
  }

  void _validatePolygonSides(int sides) {
    if (sides < 3) throw ArgumentError('A polygon needs at least 3 sides');
  }

  static void _lengths(List<double> values) {
    for (final value in values) {
      nonNegative(value, 'Each length');
    }
  }

  /// The torus formulas only hold while the tube does not overlap itself.
  static void _checkTorus(double majorRadius, double minorRadius) {
    _lengths([majorRadius, minorRadius]);
    if (minorRadius > majorRadius) {
      throw ArgumentError('Major radius must not be below minor radius');
    }
  }

  static void _angle(double degrees) => inRange(degrees, 0, 360, 'Angle');

  static void _checkTriangle(double a, double b, double c) {
    if (math.min(a, math.min(b, c)) <= 0 || heronArea(a, b, c).isNaN) {
      throw ArgumentError('These sides cannot form a triangle');
    }
  }

  double _toRadians(double degrees) => degrees * math.pi / 180.0;

  double _clampedAcos(double x) {
    return math.acos(x.clamp(-1.0, 1.0)) * 180.0 / math.pi;
  }
}
