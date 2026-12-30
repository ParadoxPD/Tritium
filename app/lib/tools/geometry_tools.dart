import 'package:app/core/number_format.dart';
import 'package:app/services/geometry_service.dart';
import 'package:app/tools/tool.dart';

final _service = GeometryService();

Tool _tool(
  String id,
  String name,
  List<ToolField> fields,
  Map<String, Object?> Function(ToolInput) compute,
) => Tool('geometry.$id', name, ToolCategory.geometry, fields, compute);

List<ToolField> _numbers(Map<String, String> fields) => [
  for (final MapEntry(:key, :value) in fields.entries)
    ToolField.number(key, value),
];

final _twoPoints = _numbers({'x₁': '0', 'y₁': '0', 'x₂': '3', 'y₂': '4'});

/// Shapes, solids and coordinate geometry.
final geometryTools = [
  _tool('circle', 'Circle', _numbers({'Radius': '5'}), (i) {
    final r = i.number(0);
    return {
      'Area': _service.circleArea(r),
      'Circumference': _service.circleCircumference(r),
    };
  }),
  _tool(
    'sector',
    'Circle Sector & Segment',
    _numbers({'Radius': '5', 'Angle (°)': '90'}),
    (i) {
      final (r, angle) = (i.number(0), i.number(1));
      return {
        'Arc length': _service.circleArcLength(r, angle),
        'Sector area': _service.circleSectorArea(r, angle),
        'Segment area': _service.segmentArea(r, angle),
      };
    },
  ),
  _tool(
    'triangle',
    'Triangle (3 sides)',
    _numbers({'Side a': '3', 'Side b': '4', 'Side c': '5'}),
    (i) {
      final (a, b, c) = (i.number(0), i.number(1), i.number(2));
      final angles = _service.triangleAnglesFromSides(a, b, c);
      return {
        'Area': _service.triangleAreaHeron(a, b, c),
        'Perimeter': _service.trianglePerimeter(a, b, c),
        'Angle A (°)': angles[0],
        'Angle B (°)': angles[1],
        'Angle C (°)': angles[2],
        'Right triangle': _service.isRightTriangle(a, b, c),
        'Type': _service.triangleKind(a, b, c),
      };
    },
  ),
  _tool(
    'triangle_base',
    'Triangle (base & height)',
    _numbers({'Base': '6', 'Height': '4'}),
    (i) => {'Area': _service.triangleAreaBaseHeight(i.number(0), i.number(1))},
  ),
  _tool('rectangle', 'Rectangle', _numbers({'Length': '4', 'Width': '3'}), (i) {
    final (l, w) = (i.number(0), i.number(1));
    return {
      'Area': _service.rectangleArea(l, w),
      'Perimeter': _service.rectanglePerimeter(l, w),
      'Diagonal': _service.rectangleDiagonal(l, w),
    };
  }),
  _tool(
    'parallelogram',
    'Parallelogram',
    _numbers({'Base': '6', 'Side': '5', 'Height': '4'}),
    (i) => {
      'Area': _service.parallelogramArea(i.number(0), i.number(2)),
      'Perimeter': _service.parallelogramPerimeter(i.number(0), i.number(1)),
    },
  ),
  _tool(
    'trapezoid',
    'Trapezoid',
    _numbers({
      'Parallel side a': '8',
      'Parallel side b': '4',
      'Side c': '5',
      'Side d': '5',
      'Height': '4',
    }),
    (i) => {
      'Area': _service.trapezoidArea(i.number(0), i.number(1), i.number(4)),
      'Perimeter': _service.trapezoidPerimeter(
        i.number(0),
        i.number(1),
        i.number(2),
        i.number(3),
      ),
    },
  ),
  _tool(
    'rhombus',
    'Rhombus',
    _numbers({'Diagonal 1': '6', 'Diagonal 2': '8'}),
    (i) {
      final (d1, d2) = (i.number(0), i.number(1));
      // The diagonals meet at right angles and halve each other.
      final side = _service.rectangleDiagonal(d1 / 2, d2 / 2);
      return {
        'Area': _service.rhombusAreaFromDiagonals(d1, d2),
        'Side': side,
        'Perimeter': _service.rhombusPerimeter(side),
      };
    },
  ),
  _tool(
    'regular_polygon',
    'Regular Polygon',
    const [
      ToolField.whole('Number of sides', '6'),
      ToolField.number('Side length', '2'),
    ],
    (i) => {
      'Area': _service.regularPolygonArea(i.whole(0), i.number(1)),
      'Perimeter': _service.regularPolygonPerimeter(i.whole(0), i.number(1)),
    },
  ),
  _tool(
    'polygon',
    'Polygon from Points',
    const [
      ToolField.numbers('x coordinates', '0, 4, 4, 0'),
      ToolField.numbers('y coordinates', '0, 0, 3, 3'),
    ],
    (i) {
      final (xs, ys) = (i.numbers(0), i.numbers(1));
      if (xs.length != ys.length) {
        throw ArgumentError('Enter as many x as y coordinates');
      }
      return {
        'Area': _service.polygonArea([
          for (var k = 0; k < xs.length; k++) (xs[k], ys[k]),
        ]),
      };
    },
  ),
  _tool(
    'ellipse',
    'Ellipse',
    _numbers({'Major radius': '5', 'Minor radius': '3'}),
    (i) => {
      'Area': _service.ellipseArea(i.number(0), i.number(1)),
      'Perimeter (approx.)': _service.ellipsePerimeterApprox(
        i.number(0),
        i.number(1),
      ),
    },
  ),
  _tool(
    'annulus',
    'Ring (Annulus)',
    _numbers({'Outer radius': '5', 'Inner radius': '3'}),
    (i) => {'Area': _service.annulusArea(i.number(0), i.number(1))},
  ),
  _tool('cube', 'Cube', _numbers({'Side': '3'}), (i) {
    final a = i.number(0);
    return {
      'Volume': _service.cubeVolume(a),
      'Surface area': _service.cubeSurfaceArea(a),
      'Diagonal': _service.cubeDiagonal(a),
    };
  }),
  _tool(
    'cuboid',
    'Cuboid',
    _numbers({'Length': '4', 'Width': '3', 'Height': '2'}),
    (i) {
      final (l, w, h) = (i.number(0), i.number(1), i.number(2));
      return {
        'Volume': _service.cuboidVolume(l, w, h),
        'Surface area': _service.cuboidSurfaceArea(l, w, h),
        'Diagonal': _service.cuboidDiagonal(l, w, h),
      };
    },
  ),
  _tool(
    'sphere',
    'Sphere',
    _numbers({'Radius': '3'}),
    (i) => {
      'Volume': _service.sphereVolume(i.number(0)),
      'Surface area': _service.sphereSurfaceArea(i.number(0)),
    },
  ),
  _tool('cylinder', 'Cylinder', _numbers({'Radius': '3', 'Height': '5'}), (i) {
    final (r, h) = (i.number(0), i.number(1));
    return {
      'Volume': _service.cylinderVolume(r, h),
      'Lateral area': _service.cylinderLateralArea(r, h),
      'Total area': _service.cylinderTotalArea(r, h),
    };
  }),
  _tool('cone', 'Cone', _numbers({'Radius': '3', 'Height': '4'}), (i) {
    final (r, h) = (i.number(0), i.number(1));
    return {
      'Volume': _service.coneVolume(r, h),
      'Slant height': _service.coneSlantHeight(r, h),
      'Surface area': _service.coneSurfaceArea(r, h),
    };
  }),
  _tool(
    'frustum',
    'Truncated Cone',
    _numbers({'Radius 1': '3', 'Radius 2': '2', 'Height': '4'}),
    (i) => {
      'Volume': _service.frustumConeVolume(
        i.number(0),
        i.number(1),
        i.number(2),
      ),
    },
  ),
  _tool(
    'frustum_square',
    'Square Frustum',
    _numbers({'Bottom side': '6', 'Top side': '3', 'Height': '4'}),
    (i) => {
      'Volume': _service.squareFrustumVolume(
        i.number(0),
        i.number(1),
        i.number(2),
      ),
      'Surface area': _service.squareFrustumSurfaceArea(
        i.number(0),
        i.number(1),
        i.number(2),
      ),
    },
  ),
  _tool(
    'pyramid_triangle',
    'Triangular Pyramid (equilateral base)',
    _numbers({'Base side': '6', 'Height': '4'}),
    (i) => {
      'Volume': _service.equilateralPyramidVolume(i.number(0), i.number(1)),
      'Surface area': _service.equilateralPyramidSurfaceArea(
        i.number(0),
        i.number(1),
      ),
    },
  ),
  _tool(
    'pyramid_triangle_general',
    'Triangular Pyramid (3 sides)',
    _numbers({'Side a': '3', 'Side b': '4', 'Side c': '5', 'Height': '6'}),
    (i) => {
      'Base area': _service.triangleAreaHeron(
        i.number(0),
        i.number(1),
        i.number(2),
      ),
      'Volume': _service.triangularPyramidVolume(
        i.number(0),
        i.number(1),
        i.number(2),
        i.number(3),
      ),
    },
  ),
  _tool(
    'pyramid',
    'Square Pyramid',
    _numbers({'Base side': '6', 'Height': '4'}),
    (i) => {
      'Volume': _service.squarePyramidVolume(i.number(0), i.number(1)),
      'Surface area': _service.squarePyramidSurfaceArea(
        i.number(0),
        i.number(1),
      ),
    },
  ),
  _tool(
    'prism',
    'Triangular Prism',
    _numbers({'Triangle base': '3', 'Triangle height': '4', 'Length': '10'}),
    (i) => {
      'Volume': _service.triangularPrismVolume(
        i.number(0),
        i.number(1),
        i.number(2),
      ),
    },
  ),
  _tool(
    'prism_sides',
    'Triangular Prism (3 sides)',
    _numbers({'Side a': '3', 'Side b': '4', 'Side c': '5', 'Length': '10'}),
    (i) => {
      'Volume': _service.triangularPrismVolumeFromSides(
        i.number(0),
        i.number(1),
        i.number(2),
        i.number(3),
      ),
      'Surface area': _service.triangularPrismSurfaceArea(
        i.number(0),
        i.number(1),
        i.number(2),
        i.number(3),
      ),
    },
  ),
  _tool(
    'prism_hexagonal',
    'Hexagonal Prism',
    _numbers({'Base side': '2', 'Length': '5'}),
    (i) => {
      'Volume': _service.hexagonalPrismVolume(i.number(0), i.number(1)),
      'Surface area': _service.hexagonalPrismSurfaceArea(
        i.number(0),
        i.number(1),
      ),
    },
  ),
  _tool(
    'torus',
    'Torus',
    _numbers({'Major radius': '5', 'Minor radius': '2'}),
    (i) => {
      'Volume': _service.torusVolume(i.number(0), i.number(1)),
      'Surface area': _service.torusSurfaceArea(i.number(0), i.number(1)),
    },
  ),
  _tool(
    'ellipsoid',
    'Ellipsoid',
    _numbers({'Radius a': '3', 'Radius b': '4', 'Radius c': '5'}),
    (i) => {
      'Volume': _service.ellipsoidVolume(i.number(0), i.number(1), i.number(2)),
    },
  ),
  _tool('points_2d', 'Two Points (2D)', _twoPoints, (i) {
    final (x1, y1, x2, y2) = (
      i.number(0),
      i.number(1),
      i.number(2),
      i.number(3),
    );
    final (mx, my) = _service.midpoint2D(x1, y1, x2, y2);
    return {
      'Distance': _service.distance2D(x1, y1, x2, y2),
      'Midpoint x': mx,
      'Midpoint y': my,
    };
  }),
  _tool(
    'points_3d',
    'Two Points (3D)',
    _numbers({
      'x₁': '0',
      'y₁': '0',
      'z₁': '0',
      'x₂': '2',
      'y₂': '3',
      'z₂': '6',
    }),
    (i) {
      final v = [for (var k = 0; k < 6; k++) i.number(k)];
      final (x, y, z) = _service.midpoint3D(v[0], v[1], v[2], v[3], v[4], v[5]);
      return {
        'Distance': _service.distance3D(v[0], v[1], v[2], v[3], v[4], v[5]),
        'Midpoint x': x,
        'Midpoint y': y,
        'Midpoint z': z,
      };
    },
  ),
  _tool('line', 'Line through Two Points', _twoPoints, (i) {
    final (x1, y1, x2, y2) = (
      i.number(0),
      i.number(1),
      i.number(2),
      i.number(3),
    );
    final (a, b, c) = _service.lineStandardFromPoints(x1, y1, x2, y2);
    final coefficients = {'a in ax + by + c = 0': a, 'b': b, 'c': c};
    if (x1 == x2) return {'Slope': 'Vertical line', ...coefficients};
    final m = _service.slope(x1, y1, x2, y2);
    if (!m.isFinite || !(m * x1).isFinite) {
      throw ArgumentError('These points are too close or too far apart');
    }
    return {
      'Slope': m,
      'Slope-intercept form': _service.lineEquationSlopeIntercept(
        m,
        y1 - m * x1,
      ),
      'Point-slope form': _service.lineEquationPointSlope(x1, y1, m),
      ...coefficients,
    };
  }),
  _tool(
    'intersection',
    'Intersection of Two Lines',
    _numbers({
      'a₁ in a₁x + b₁y + c₁ = 0': '1',
      'b₁': '-1',
      'c₁': '0',
      'a₂ in a₂x + b₂y + c₂ = 0': '1',
      'b₂': '1',
      'c₂': '-2',
    }),
    (i) {
      final v = [for (var k = 0; k < 6; k++) i.number(k)];
      if (v[0] == 0 && v[1] == 0 || v[3] == 0 && v[4] == 0) {
        throw ArgumentError('a and b of a line must not both be 0');
      }
      final point = _service.lineLineIntersection(
        v[0],
        v[1],
        v[2],
        v[3],
        v[4],
        v[5],
      );
      return point == null
          ? {'Intersection': 'None, the lines are parallel'}
          : {'x': point.$1, 'y': point.$2};
    },
  ),
  _tool(
    'circle_general',
    'Circle from General Form',
    _numbers({'D': '-2', 'E': '4', 'F': '-4'}),
    (i) {
      final (h, k, r) = _service.circleFromGeneralForm(
        i.number(0),
        i.number(1),
        i.number(2),
      );
      return {'Center x': h, 'Center y': k, 'Radius': r};
    },
  ),
  _tool(
    'line_circle',
    'Line and Circle',
    _numbers({
      'a in ax + by + c = 0': '1',
      'b': '-1',
      'c': '0',
      'Circle center x': '0',
      'Circle center y': '0',
      'Radius': '2',
    }),
    (i) {
      final v = [for (var k = 0; k < 6; k++) i.number(k)];
      final points = _service.lineCircleIntersections(
        v[0],
        v[1],
        v[2],
        v[3],
        v[4],
        v[5],
      );
      return {
        'Intersections': points.length.toDouble(),
        for (final (n, (x, y)) in points.indexed)
          'Point ${n + 1}': '(${formatNumber(x)}, ${formatNumber(y)})',
      };
    },
  ),
  _tool(
    'circle_equation',
    'Circle Equation',
    _numbers({'Center x': '1', 'Center y': '2', 'Radius': '3'}),
    (i) => {
      'Equation': _service.circleEquationCenterRadius(
        i.number(0),
        i.number(1),
        i.number(2),
      ),
    },
  ),
];
