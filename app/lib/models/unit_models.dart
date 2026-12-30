import 'package:flutter/material.dart';

/// A unit and its relation to the base unit of its category.
class UnitDefinition {
  final String name;
  final String symbol;

  /// How many of this unit make one base unit: 1000 for mm when the base is m.
  final double factor;

  /// Conversions for units that are not a plain multiple of the base, such as
  /// °F. When set, they replace [factor].
  final double Function(double)? toBase;
  final double Function(double)? fromBase;

  const UnitDefinition({
    required this.name,
    required this.symbol,
    this.factor = 1.0,
    this.toBase,
    this.fromBase,
  });

  double convertToBase(double value) => toBase?.call(value) ?? value / factor;

  double convertFromBase(double value) =>
      fromBase?.call(value) ?? value * factor;
}

/// A physical quantity and the units it can be expressed in.
class CategoryDefinition {
  final String name;
  final IconData icon;

  /// Heading the category is listed under, such as "Physics / Mechanics".
  final String domain;
  final List<UnitDefinition> units;

  /// Smallest possible value in the base unit, or null when unlimited.
  final double? minimum;

  const CategoryDefinition({
    required this.name,
    required this.icon,
    required this.domain,
    required this.units,
    this.minimum,
  });
}
