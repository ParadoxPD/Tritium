import 'dart:math' as math;

class GeometryService {
  static const double _epsilon = 1e-10;

  double circleArea(double radius) => math.pi * radius * radius;

  double circleCircumference(double radius) => 2 * math.pi * radius;

  double circleArcLength(double radius, double angleDegrees) {
    return 2 * math.pi * radius * (angleDegrees / 360.0);
  }

  double circleSectorArea(double radius, double angleDegrees) {
    return math.pi * radius * radius * (angleDegrees / 360.0);
  }

  double triangleAreaHeron(double a, double b, double c) {
    final s = (a + b + c) / 2.0;
    final term = s * (s - a) * (s - b) * (s - c);
    if (term < 0) {
      throw ArgumentError('Invalid triangle sides');
    }
    return math.sqrt(term);
  }

  double triangleAreaBaseHeight(double base, double height) {
    return 0.5 * base * height;
  }

  double trianglePerimeter(double a, double b, double c) => a + b + c;

  List<double> triangleAnglesFromSides(double a, double b, double c) {
    final alpha = _clampedAcos((b * b + c * c - a * a) / (2 * b * c));
    final beta = _clampedAcos((a * a + c * c - b * b) / (2 * a * c));
    final gamma = 180.0 - alpha - beta;
    return [alpha, beta, gamma];
  }

  bool isRightTriangle(double a, double b, double c) {
    final sides = [a, b, c]..sort();
    return (sides[0] * sides[0] + sides[1] * sides[1] - sides[2] * sides[2])
            .abs() <
        _epsilon;
  }

  double rectangleArea(double length, double width) => length * width;

  double rectanglePerimeter(double length, double width) => 2 * (length + width);

  double rectangleDiagonal(double length, double width) {
    return math.sqrt(length * length + width * width);
  }

  double parallelogramArea(double base, double height) => base * height;

  double parallelogramPerimeter(double a, double b) => 2 * (a + b);

  double trapezoidArea(double a, double b, double height) {
    return 0.5 * (a + b) * height;
  }

  double trapezoidPerimeter(double a, double b, double c, double d) {
    return a + b + c + d;
  }

  double rhombusAreaFromDiagonals(double d1, double d2) => 0.5 * d1 * d2;

  double rhombusPerimeter(double side) => 4 * side;

  double regularPolygonPerimeter(int sides, double sideLength) {
    _validatePolygonSides(sides);
    return sides * sideLength;
  }

  double regularPolygonArea(int sides, double sideLength) {
    _validatePolygonSides(sides);
    return (sides * sideLength * sideLength) /
        (4 * math.tan(math.pi / sides));
  }

  double ellipseArea(double majorRadius, double minorRadius) {
    return math.pi * majorRadius * minorRadius;
  }

  double ellipsePerimeterApprox(double majorRadius, double minorRadius) {
    // Ramanujan approximation.
    final h = math.pow(majorRadius - minorRadius, 2) /
        math.pow(majorRadius + minorRadius, 2);
    return math.pi *
        (majorRadius + minorRadius) *
        (1 + 3 * h / (10 + math.sqrt(4 - 3 * h)));
  }

  double annulusArea(double outerRadius, double innerRadius) {
    if (outerRadius < innerRadius) {
      throw ArgumentError('Outer radius must be >= inner radius');
    }
    return math.pi * (outerRadius * outerRadius - innerRadius * innerRadius);
  }

  double segmentArea(double radius, double angleDegrees) {
    final theta = _toRadians(angleDegrees);
    return 0.5 * radius * radius * (theta - math.sin(theta));
  }

  double cubeVolume(double side) => math.pow(side, 3).toDouble();

  double cubeSurfaceArea(double side) => 6 * side * side;

  double cubeDiagonal(double side) => side * math.sqrt(3);

  double cuboidVolume(double l, double w, double h) => l * w * h;

  double cuboidSurfaceArea(double l, double w, double h) {
    return 2 * (l * w + w * h + l * h);
  }

  double cuboidDiagonal(double l, double w, double h) {
    return math.sqrt(l * l + w * w + h * h);
  }

  double sphereVolume(double radius) => (4 / 3) * math.pi * math.pow(radius, 3);

  double sphereSurfaceArea(double radius) => 4 * math.pi * radius * radius;

  double cylinderVolume(double radius, double height) {
    return math.pi * radius * radius * height;
  }

  double cylinderLateralArea(double radius, double height) {
    return 2 * math.pi * radius * height;
  }

  double cylinderTotalArea(double radius, double height) {
    return cylinderLateralArea(radius, height) + 2 * math.pi * radius * radius;
  }

  double coneVolume(double radius, double height) {
    return (1 / 3) * math.pi * radius * radius * height;
  }

  double coneSlantHeight(double radius, double height) {
    return math.sqrt(radius * radius + height * height);
  }

  double coneSurfaceArea(double radius, double height) {
    final slant = coneSlantHeight(radius, height);
    return math.pi * radius * (radius + slant);
  }

  double squarePyramidVolume(double baseSide, double height) {
    return (1 / 3) * baseSide * baseSide * height;
  }

  double squarePyramidSurfaceArea(double baseSide, double height) {
    final slant = math.sqrt(math.pow(baseSide / 2, 2) + height * height);
    return baseSide * baseSide + 2 * baseSide * slant;
  }

  double triangularPrismVolume(
    double triangleBase,
    double triangleHeight,
    double prismLength,
  ) {
    return 0.5 * triangleBase * triangleHeight * prismLength;
  }

  double torusVolume(double majorRadius, double minorRadius) {
    return 2 * math.pi * math.pi * majorRadius * minorRadius * minorRadius;
  }

  double torusSurfaceArea(double majorRadius, double minorRadius) {
    return 4 * math.pi * math.pi * majorRadius * minorRadius;
  }

  double ellipsoidVolume(double a, double b, double c) {
    return (4 / 3) * math.pi * a * b * c;
  }

  double frustumConeVolume(
    double radius1,
    double radius2,
    double height,
  ) {
    return (1 / 3) *
        math.pi *
        height *
        (radius1 * radius1 + radius1 * radius2 + radius2 * radius2);
  }

  double distance2D(double x1, double y1, double x2, double y2) {
    final dx = x2 - x1;
    final dy = y2 - y1;
    return math.sqrt(dx * dx + dy * dy);
  }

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
    return math.sqrt(dx * dx + dy * dy + dz * dz);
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
    final dx = x2 - x1;
    if (dx.abs() < _epsilon) {
      throw ArgumentError('Slope is undefined for vertical lines');
    }
    return (y2 - y1) / dx;
  }

  String lineEquationSlopeIntercept(double m, double b) {
    return 'y = ${m}x + $b';
  }

  String lineEquationPointSlope(double x0, double y0, double m) {
    return 'y - $y0 = $m(x - $x0)';
  }

  (double, double, double) lineStandardFromPoints(
    double x1,
    double y1,
    double x2,
    double y2,
  ) {
    final a = y1 - y2;
    final b = x2 - x1;
    final c = x1 * y2 - x2 * y1;
    return (a, b, c);
  }

  String circleEquationCenterRadius(double h, double k, double r) {
    return '(x - $h)^2 + (y - $k)^2 = ${r * r}';
  }

  (double, double)? lineLineIntersection(
    double a1,
    double b1,
    double c1,
    double a2,
    double b2,
    double c2,
  ) {
    final det = a1 * b2 - a2 * b1;
    if (det.abs() < _epsilon) {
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
    if (sides < 3 || sides > 12) {
      throw ArgumentError('Regular polygon sides must be between 3 and 12');
    }
  }

  double _toRadians(double degrees) => degrees * math.pi / 180.0;

  double _clampedAcos(double x) {
    return math.acos(x.clamp(-1.0, 1.0)) * 180.0 / math.pi;
  }
}
