import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../models/unit_models.dart';

/// Every unit category with the factors that convert to its base unit.
class UnitData {
  // Domains for grouping
  static const String dMath = "Mathematics / General";
  static const String dPhysics = "Physics / Mechanics";
  static const String dElec = "Electricity & Electronics";
  static const String dChem = "Chemistry / Science";
  static const String dBio = "Biology / Medical";
  static const String dEng = "Engineering / Tools";
  static const String dGeo = "Geography / Earth";
  static const String dComp = "Computing / Data";
  static const String dPrac = "Everyday / Practical";
  static const String dSound = "Sound / Acoustics";
  static const String dOpt = "Optics / Light";
  static const String dRad = "Radiation / Nuclear";

  static final List<CategoryDefinition> categories = [
    // --- MATHEMATICS ---
    CategoryDefinition(
      name: 'Length',
      domain: dMath,
      icon: Icons.straighten,
      units: [
        UnitDefinition(name: 'Meter', symbol: 'm', factor: 1.0),
        UnitDefinition(name: 'Kilometer', symbol: 'km', factor: 0.001),
        UnitDefinition(name: 'Centimeter', symbol: 'cm', factor: 100.0),
        UnitDefinition(name: 'Millimeter', symbol: 'mm', factor: 1000.0),
        UnitDefinition(name: 'Micrometer', symbol: 'µm', factor: 1e6),
        UnitDefinition(name: 'Nanometer', symbol: 'nm', factor: 1e9),
        UnitDefinition(name: 'Inch', symbol: 'in', factor: 1 / 0.0254),
        UnitDefinition(name: 'Foot', symbol: 'ft', factor: 1 / 0.3048),
        UnitDefinition(name: 'Yard', symbol: 'yd', factor: 1 / 0.9144),
        UnitDefinition(name: 'Mile', symbol: 'mi', factor: 1 / 1609.344),
        UnitDefinition(name: 'Nautical Mile', symbol: 'nmi', factor: 1 / 1852),
      ],
    ),
    CategoryDefinition(
      name: 'Area',
      domain: dMath,
      icon: Icons.layers,
      units: [
        UnitDefinition(name: 'Square Meter', symbol: 'm²', factor: 1.0),
        UnitDefinition(name: 'Sq. Kilometer', symbol: 'km²', factor: 1e-6),
        UnitDefinition(name: 'Sq. Centimeter', symbol: 'cm²', factor: 10000.0),
        UnitDefinition(name: 'Sq. Inch', symbol: 'in²', factor: 1 / 0.00064516),
        UnitDefinition(name: 'Hectare', symbol: 'ha', factor: 0.0001),
        UnitDefinition(name: 'Acre', symbol: 'ac', factor: 1 / 4046.8564224),
        UnitDefinition(name: 'Sq. Foot', symbol: 'ft²', factor: 1 / 0.09290304),
        UnitDefinition(
          name: 'Sq. Mile',
          symbol: 'mi²',
          factor: 1 / 2589988.110336,
        ),
      ],
    ),

    CategoryDefinition(
      name: 'Volume',
      domain: dMath,
      icon: Icons.opacity,
      units: [
        UnitDefinition(name: 'Cubic Meter', symbol: 'm³', factor: 1.0),
        UnitDefinition(name: 'Liter', symbol: 'L', factor: 1000.0),
        UnitDefinition(name: 'Milliliter', symbol: 'mL', factor: 1e6),
        UnitDefinition(name: 'Cubic Centimeter', symbol: 'cc', factor: 1e6),
        UnitDefinition(
          name: 'Cubic Inch',
          symbol: 'in³',
          factor: 1 / 1.6387064e-5,
        ),
        UnitDefinition(
          name: 'Cubic Foot',
          symbol: 'ft³',
          factor: 1 / 0.028316846592,
        ),
        UnitDefinition(
          name: 'Gallon (US)',
          symbol: 'gal US',
          factor: 1 / 0.003785411784,
        ),
        UnitDefinition(
          name: 'Gallon (UK)',
          symbol: 'gal UK',
          factor: 1 / 0.00454609,
        ),
        UnitDefinition(name: 'Quart', symbol: 'qt', factor: 4 / 0.003785411784),
        UnitDefinition(name: 'Pint', symbol: 'pt', factor: 8 / 0.003785411784),
        UnitDefinition(name: 'Cup', symbol: 'cup', factor: 16 / 0.003785411784),
      ],
    ),
    CategoryDefinition(
      name: 'Angle',
      domain: dMath,
      icon: Icons.architecture,
      units: [
        UnitDefinition(name: 'Degree', symbol: '°', factor: 1.0),
        UnitDefinition(name: 'Radian', symbol: 'rad', factor: math.pi / 180),
        UnitDefinition(name: 'Gradian', symbol: 'gon', factor: 10 / 9),
        UnitDefinition(name: 'Revolution', symbol: 'rev', factor: 1 / 360),
      ],
    ),

    // --- PHYSICS ---
    CategoryDefinition(
      name: 'Mass',
      domain: dPhysics,
      icon: Icons.scale,
      units: [
        UnitDefinition(name: 'Kilogram', symbol: 'kg', factor: 1.0),
        UnitDefinition(name: 'Gram', symbol: 'g', factor: 1000.0),
        UnitDefinition(name: 'Milligram', symbol: 'mg', factor: 1e6),
        UnitDefinition(name: 'Microgram', symbol: 'µg', factor: 1e9),
        UnitDefinition(name: 'Tonne', symbol: 't', factor: 0.001),
        UnitDefinition(name: 'Pound', symbol: 'lb', factor: 1 / 0.45359237),
        UnitDefinition(name: 'Ounce', symbol: 'oz', factor: 16 / 0.45359237),
        UnitDefinition(
          name: 'Atomic Mass Unit',
          symbol: 'u',
          factor: 1 / 1.6605390666e-27,
        ),
      ],
    ),

    CategoryDefinition(
      name: 'Time',
      domain: dPhysics,
      icon: Icons.schedule,
      units: [
        UnitDefinition(name: 'Second', symbol: 's', factor: 1.0),
        UnitDefinition(name: 'Millisecond', symbol: 'ms', factor: 1000.0),
        UnitDefinition(name: 'Microsecond', symbol: 'µs', factor: 1e6),
        UnitDefinition(name: 'Minute', symbol: 'min', factor: 1 / 60),
        UnitDefinition(name: 'Hour', symbol: 'h', factor: 1 / 3600),
        UnitDefinition(name: 'Day', symbol: 'd', factor: 1 / 86400),
        UnitDefinition(name: 'Year', symbol: 'yr', factor: 1 / 31536000),
      ],
    ),

    CategoryDefinition(
      name: 'Acceleration',
      domain: dPhysics,
      icon: Icons.speed,
      units: [
        UnitDefinition(name: 'Meters/sec²', symbol: 'm/s²', factor: 1.0),
        UnitDefinition(name: 'G-force', symbol: 'g', factor: 1 / 9.80665),
        UnitDefinition(name: 'Feet/sec²', symbol: 'ft/s²', factor: 1 / 0.3048),
      ],
    ),

    CategoryDefinition(
      name: 'Pressure',
      domain: dPhysics,
      icon: Icons.compress,
      units: [
        UnitDefinition(name: 'Pascal', symbol: 'Pa', factor: 1.0),
        UnitDefinition(name: 'Kilopascal', symbol: 'kPa', factor: 0.001),
        UnitDefinition(name: 'Bar', symbol: 'bar', factor: 1e-5),
        UnitDefinition(name: 'Atmosphere', symbol: 'atm', factor: 1 / 101325),
        UnitDefinition(name: 'Torr', symbol: 'Torr', factor: 760 / 101325),
        UnitDefinition(name: 'mmHg', symbol: 'mmHg', factor: 1 / 133.322387415),
        UnitDefinition(
          name: 'PSI',
          symbol: 'psi',
          factor: 1 / 6894.757293168361,
        ),
      ],
    ),

    CategoryDefinition(
      name: 'Density',
      domain: dPhysics,
      icon: Icons.grain,
      units: [
        UnitDefinition(name: 'kg/m³', symbol: 'kg/m³', factor: 1.0),
        UnitDefinition(name: 'g/cm³', symbol: 'g/cm³', factor: 0.001),
        UnitDefinition(
          name: 'lb/ft³',
          symbol: 'lb/ft³',
          factor: 0.028316846592 / 0.45359237,
        ),
      ],
    ),

    CategoryDefinition(
      name: 'Frequency',
      domain: dPhysics,
      icon: Icons.waves,
      units: [
        UnitDefinition(name: 'Hertz', symbol: 'Hz', factor: 1.0),
        UnitDefinition(name: 'Kilohertz', symbol: 'kHz', factor: 0.001),
        UnitDefinition(name: 'Megahertz', symbol: 'MHz', factor: 1e-6),
        UnitDefinition(name: 'Gigahertz', symbol: 'GHz', factor: 1e-9),
      ],
    ),

    CategoryDefinition(
      name: 'Power',
      domain: dEng,
      icon: Icons.power,
      units: [
        UnitDefinition(name: 'Watt', symbol: 'W', factor: 1.0),
        UnitDefinition(name: 'Kilowatt', symbol: 'kW', factor: 0.001),
        UnitDefinition(name: 'Megawatt', symbol: 'MW', factor: 1e-6),
        UnitDefinition(
          name: 'Horsepower',
          symbol: 'hp',
          factor: 1 / 745.6998715822702,
        ),
      ],
    ),
    CategoryDefinition(
      name: 'Force',
      domain: dPhysics,
      icon: Icons.compress,
      units: [
        UnitDefinition(name: 'Newton', symbol: 'N', factor: 1.0),
        UnitDefinition(name: 'Dyne', symbol: 'dyn', factor: 1e5),
        UnitDefinition(
          name: 'Pound-force',
          symbol: 'lbf',
          factor: 1 / 4.4482216152605,
        ),
        UnitDefinition(
          name: 'Kilogram-force',
          symbol: 'kgf',
          factor: 1 / 9.80665,
        ),
      ],
    ),
    CategoryDefinition(
      name: 'Energy',
      domain: dPhysics,
      icon: Icons.bolt,
      units: [
        UnitDefinition(name: 'Joule', symbol: 'J', factor: 1.0),
        UnitDefinition(name: 'Kilojoule', symbol: 'kJ', factor: 0.001),
        UnitDefinition(name: 'Calorie', symbol: 'cal', factor: 1 / 4.184),
        UnitDefinition(name: 'Kilocalorie', symbol: 'kcal', factor: 1 / 4184),
        UnitDefinition(name: 'Watt-hour', symbol: 'Wh', factor: 1 / 3600),
        UnitDefinition(
          name: 'Kilowatt-hour',
          symbol: 'kWh',
          factor: 1 / 3600000,
        ),
        UnitDefinition(
          name: 'Electronvolt',
          symbol: 'eV',
          factor: 1 / 1.602176634e-19,
        ),
      ],
    ),

    // --- ELECTRICITY ---
    CategoryDefinition(
      name: 'Voltage',
      domain: dElec,
      icon: Icons.electric_bolt,
      units: [
        UnitDefinition(name: 'Volt', symbol: 'V', factor: 1.0),
        UnitDefinition(name: 'Millivolt', symbol: 'mV', factor: 1000.0),
        UnitDefinition(name: 'Kilovolt', symbol: 'kV', factor: 0.001),
      ],
    ),
    CategoryDefinition(
      name: 'Current',
      domain: dElec,
      icon: Icons.flash_on,
      units: [
        UnitDefinition(name: 'Ampere', symbol: 'A', factor: 1.0),
        UnitDefinition(name: 'Milliampere', symbol: 'mA', factor: 1000.0),
        UnitDefinition(name: 'Microampere', symbol: 'µA', factor: 1e6),
      ],
    ),
    CategoryDefinition(
      name: 'Resistance',
      domain: dElec,
      icon: Icons.power_input,
      units: [
        UnitDefinition(name: 'Ohm', symbol: 'Ω', factor: 1.0),
        UnitDefinition(name: 'Kilo-ohm', symbol: 'kΩ', factor: 0.001),
        UnitDefinition(name: 'Mega-ohm', symbol: 'MΩ', factor: 1e-6),
      ],
    ),
    CategoryDefinition(
      name: 'Capacitance',
      domain: dElec,
      icon: Icons.battery_full,
      units: [
        UnitDefinition(name: 'Farad', symbol: 'F', factor: 1.0),
        UnitDefinition(name: 'Microfarad', symbol: 'µF', factor: 1e6),
        UnitDefinition(name: 'Nanofarad', symbol: 'nF', factor: 1e9),
        UnitDefinition(name: 'Picofarad', symbol: 'pF', factor: 1e12),
      ],
    ),
    CategoryDefinition(
      name: 'Inductance',
      domain: dElec,
      icon: Icons.settings_input_component,
      units: [
        UnitDefinition(name: 'Henry', symbol: 'H', factor: 1.0),
        UnitDefinition(name: 'Millihenry', symbol: 'mH', factor: 1000.0),
        UnitDefinition(name: 'Microhenry', symbol: 'µH', factor: 1e6),
      ],
    ),

    CategoryDefinition(
      name: 'Electric Charge',
      domain: dElec,
      icon: Icons.battery_charging_full,
      units: [
        UnitDefinition(name: 'Coulomb', symbol: 'C', factor: 1.0),
        UnitDefinition(name: 'Ampere-hour', symbol: 'Ah', factor: 1 / 3600),
        UnitDefinition(name: 'Milliampere-hour', symbol: 'mAh', factor: 3.6),
      ],
    ),

    CategoryDefinition(
      // Not interchangeable with watts unless the power factor is 1.
      name: 'Apparent Power',
      domain: dElec,
      icon: Icons.power_settings_new,
      units: [
        UnitDefinition(name: 'Volt-ampere', symbol: 'VA', factor: 1.0),
        UnitDefinition(name: 'Kilovolt-ampere', symbol: 'kVA', factor: 0.001),
        UnitDefinition(name: 'Megavolt-ampere', symbol: 'MVA', factor: 1e-6),
      ],
    ),

    // --- COMPUTING ---
    CategoryDefinition(
      name: 'Data Size',
      domain: dComp,
      icon: Icons.data_usage,
      units: [
        UnitDefinition(name: 'Byte', symbol: 'B', factor: 1.0),
        UnitDefinition(name: 'Bit', symbol: 'b', factor: 8.0),
        UnitDefinition(name: 'Kilobyte', symbol: 'KB', factor: 1 / 1024),
        UnitDefinition(
          name: 'Megabyte',
          symbol: 'MB',
          factor: 1 / (1024 * 1024),
        ),
        UnitDefinition(
          name: 'Gigabyte',
          symbol: 'GB',
          factor: 1 / (1024 * 1024 * 1024),
        ),
        UnitDefinition(
          name: 'Terabyte',
          symbol: 'TB',
          factor: 1 / (1024 * 1024 * 1024 * 1024),
        ),
      ],
    ),
    CategoryDefinition(
      name: 'Data Rate',
      domain: dComp,
      icon: Icons.wifi,
      units: [
        UnitDefinition(name: 'bps', symbol: 'bps', factor: 1.0),
        UnitDefinition(name: 'kbps', symbol: 'kbps', factor: 1e-3),
        UnitDefinition(name: 'Mbps', symbol: 'Mbps', factor: 1e-6),
        UnitDefinition(name: 'Gbps', symbol: 'Gbps', factor: 1e-9),
      ],
    ),

    // --- PRACTICAL / EVERYDAY ---
    CategoryDefinition(
      name: 'Fuel Efficiency',
      domain: dPrac,
      icon: Icons.local_gas_station,
      units: [
        UnitDefinition(name: 'Kilometer / Liter', symbol: 'km/L', factor: 1.0),
        UnitDefinition(
          name: 'Miles / Gallon (US)',
          symbol: 'mpg',
          factor: 3.785411784 / 1.609344,
        ),
        // L/100km is inverse, requires a custom formula
        UnitDefinition(
          name: 'L/100km',
          symbol: 'L/100',
          toBase: (v) => 100 / v,
          fromBase: (v) => 100 / v,
        ),
      ],
    ),
    CategoryDefinition(
      name: 'Temperature',
      domain: dPhysics,
      icon: Icons.thermostat,
      minimum: 0, // Absolute zero, in the base unit (kelvin).
      units: [
        UnitDefinition(
          name: 'Celsius',
          symbol: '°C',
          toBase: (v) => v + 273.15,
          fromBase: (v) => v - 273.15,
        ),
        UnitDefinition(
          name: 'Fahrenheit',
          symbol: '°F',
          toBase: (v) => (v - 32) * 5 / 9 + 273.15,
          fromBase: (v) => (v - 273.15) * 9 / 5 + 32,
        ),
        UnitDefinition(name: 'Kelvin', symbol: 'K', factor: 1.0),
      ],
    ),

    CategoryDefinition(
      name: 'Speed',
      domain: dPhysics,
      icon: Icons.speed,
      units: [
        UnitDefinition(name: 'Meters/sec', symbol: 'm/s', factor: 1.0),
        UnitDefinition(name: 'Km/hour', symbol: 'km/h', factor: 3.6),
        UnitDefinition(name: 'Miles/hour', symbol: 'mph', factor: 1 / 0.44704),
        UnitDefinition(name: 'Knots', symbol: 'kn', factor: 3600 / 1852),
      ],
    ),

    // ================= CHEMISTRY =================
    CategoryDefinition(
      name: 'Amount of Substance',
      domain: dChem,
      icon: Icons.science,
      units: [
        UnitDefinition(name: 'Mole', symbol: 'mol', factor: 1.0),
        UnitDefinition(name: 'Millimole', symbol: 'mmol', factor: 1000.0),
        UnitDefinition(name: 'Micromole', symbol: 'µmol', factor: 1e6),
        UnitDefinition(name: 'Kilomole', symbol: 'kmol', factor: 0.001),
      ],
    ),

    CategoryDefinition(
      name: 'Concentration',
      domain: dChem,
      icon: Icons.science,
      units: [
        UnitDefinition(name: 'Mole / Liter', symbol: 'mol/L', factor: 1.0),
        UnitDefinition(
          name: 'Millimole / Liter',
          symbol: 'mmol/L',
          factor: 1000.0,
        ),
        UnitDefinition(
          name: 'Micromole / Liter',
          symbol: 'µmol/L',
          factor: 1e6,
        ),
        UnitDefinition(
          name: 'Mole / Cubic Meter',
          symbol: 'mol/m³',
          factor: 1000.0,
        ),
      ],
    ),

    CategoryDefinition(
      name: 'Reaction Rate',
      domain: dChem,
      icon: Icons.timeline,
      units: [
        UnitDefinition(name: 'mol/(L·s)', symbol: 'mol/(L·s)', factor: 1.0),
        UnitDefinition(
          name: 'mol/(L·min)',
          symbol: 'mol/(L·min)',
          factor: 60.0,
        ),
        UnitDefinition(
          name: 'mmol/(L·s)',
          symbol: 'mmol/(L·s)',
          factor: 1000.0,
        ),
      ],
    ),

    CategoryDefinition(
      name: 'Gas Volume',
      domain: dChem,
      icon: Icons.air,
      units: [
        UnitDefinition(name: 'Liter', symbol: 'L', factor: 1.0),
        UnitDefinition(name: 'Cubic Meter', symbol: 'm³', factor: 0.001),
        UnitDefinition(name: 'Milliliter', symbol: 'mL', factor: 1000.0),
      ],
    ),

    // ================= BIOLOGY / MEDICAL =================
    CategoryDefinition(
      name: 'Mass (Micro)',
      domain: dBio,
      icon: Icons.balance,
      units: [
        UnitDefinition(name: 'Gram', symbol: 'g', factor: 1.0),
        UnitDefinition(name: 'Milligram', symbol: 'mg', factor: 1000.0),
        UnitDefinition(name: 'Microgram', symbol: 'µg', factor: 1e6),
        UnitDefinition(name: 'Nanogram', symbol: 'ng', factor: 1e9),
      ],
    ),

    CategoryDefinition(
      name: 'Length (Micro)',
      domain: dBio,
      icon: Icons.zoom_in,
      units: [
        UnitDefinition(name: 'Micrometer', symbol: 'µm', factor: 1.0),
        UnitDefinition(name: 'Nanometer', symbol: 'nm', factor: 1000.0),
        UnitDefinition(name: 'Angstrom', symbol: 'Å', factor: 10000.0),
      ],
    ),

    CategoryDefinition(
      name: 'Volume (Medical)',
      domain: dBio,
      icon: Icons.medical_services,
      units: [
        UnitDefinition(name: 'Milliliter', symbol: 'mL', factor: 1.0),
        UnitDefinition(name: 'Microliter', symbol: 'µL', factor: 1000.0),
        UnitDefinition(name: 'Drop', symbol: 'gtt', factor: 20.0), // ~0.05mL
      ],
    ),

    CategoryDefinition(
      name: 'Bio Concentration',
      domain: dBio,
      icon: Icons.colorize,
      units: [
        UnitDefinition(name: 'mg/mL', symbol: 'mg/mL', factor: 1.0),
        UnitDefinition(name: 'µg/mL', symbol: 'µg/mL', factor: 1000.0),
        // Note: IU is substance-specific, can't be converted generally
      ],
    ),

    CategoryDefinition(
      name: 'Blood Pressure',
      domain: dBio,
      icon: Icons.monitor_heart,
      units: [
        UnitDefinition(name: 'mmHg', symbol: 'mmHg', factor: 1.0),
        UnitDefinition(name: 'kPa', symbol: 'kPa', factor: 0.133322387415),
      ],
    ),
    CategoryDefinition(
      name: 'Heart Rate',
      domain: dBio,
      icon: Icons.favorite,
      units: [
        UnitDefinition(name: 'Beats per Minute', symbol: 'bpm', factor: 1.0),
        UnitDefinition(name: 'Hertz', symbol: 'Hz', factor: 1 / 60),
      ],
    ),

    // ================= ENGINEERING =================
    CategoryDefinition(
      name: 'Torque',
      domain: dEng,
      icon: Icons.settings,
      units: [
        UnitDefinition(name: 'Newton-meter', symbol: 'N·m', factor: 1.0),
        UnitDefinition(
          name: 'Pound-foot',
          symbol: 'lb·ft',
          factor: 1 / 1.3558179483314004,
        ),
      ],
    ),
    CategoryDefinition(
      name: 'Stress',
      domain: dEng,
      icon: Icons.straighten,
      units: [
        UnitDefinition(name: 'Pascal', symbol: 'Pa', factor: 1.0),
        UnitDefinition(name: 'Megapascal', symbol: 'MPa', factor: 1e-6),
        UnitDefinition(name: 'Gigapascal', symbol: 'GPa', factor: 1e-9),
        UnitDefinition(
          name: 'PSI',
          symbol: 'psi',
          factor: 1 / 6894.757293168361,
        ),
      ],
    ),

    CategoryDefinition(
      name: 'Strain',
      domain: dEng,
      icon: Icons.compress,
      units: [
        UnitDefinition(name: 'Unitless', symbol: '', factor: 1.0),
        UnitDefinition(name: 'Percent', symbol: '%', factor: 100.0),
      ],
    ),

    CategoryDefinition(
      name: 'Flow Rate',
      domain: dEng,
      icon: Icons.water_drop,
      units: [
        UnitDefinition(name: 'm³/s', symbol: 'm³/s', factor: 1.0),
        UnitDefinition(name: 'L/s', symbol: 'L/s', factor: 1000.0),
        UnitDefinition(name: 'L/min', symbol: 'L/min', factor: 60000.0),
        UnitDefinition(name: 'CFM', symbol: 'CFM', factor: 60 / 0.028316846592),
        UnitDefinition(
          name: 'Gallon/min',
          symbol: 'GPM',
          factor: 60 / 0.003785411784,
        ),
      ],
    ),

    CategoryDefinition(
      name: 'Viscosity',
      domain: dEng,
      icon: Icons.water,
      units: [
        UnitDefinition(name: 'Pascal-second', symbol: 'Pa·s', factor: 1.0),
        UnitDefinition(name: 'Poise', symbol: 'P', factor: 10.0),
        UnitDefinition(name: 'Centipoise', symbol: 'cP', factor: 1000.0),
      ],
    ),

    CategoryDefinition(
      name: 'Rotational Speed',
      domain: dEng,
      icon: Icons.rotate_right,
      units: [
        UnitDefinition(name: 'RPM', symbol: 'RPM', factor: 1.0),
        UnitDefinition(
          name: 'rad/s',
          symbol: 'rad/s',
          factor: 2 * math.pi / 60,
        ),
        UnitDefinition(name: 'Degrees/s', symbol: '°/s', factor: 6.0),
      ],
    ),

    // ================= GEOGRAPHY =================
    CategoryDefinition(
      name: 'Land Area',
      domain: dGeo,
      icon: Icons.map,
      units: [
        UnitDefinition(name: 'Square Kilometer', symbol: 'km²', factor: 1.0),
        UnitDefinition(name: 'Hectare', symbol: 'ha', factor: 100.0),
        UnitDefinition(name: 'Acre', symbol: 'ac', factor: 1e6 / 4046.8564224),
      ],
    ),
    CategoryDefinition(
      name: 'Elevation',
      domain: dGeo,
      icon: Icons.terrain,
      units: [
        UnitDefinition(name: 'Meter', symbol: 'm', factor: 1.0),
        UnitDefinition(name: 'Foot', symbol: 'ft', factor: 1 / 0.3048),
        UnitDefinition(name: 'Kilometer', symbol: 'km', factor: 0.001),
        UnitDefinition(name: 'Mile', symbol: 'mi', factor: 1 / 1609.344),
      ],
    ),

    CategoryDefinition(
      name: 'Coordinates',
      domain: dGeo,
      icon: Icons.location_on,
      units: [
        UnitDefinition(name: 'Degree', symbol: '°', factor: 1.0),
        UnitDefinition(name: 'Minute', symbol: '′', factor: 60.0),
        UnitDefinition(name: 'Second', symbol: '″', factor: 3600.0),
      ],
    ),

    // TODO: Seismic Energy (Richter/Moment magnitude) uses logarithmic scale
    // and cannot be converted linearly - would need special handling

    // ==================== ADDITIONAL USEFUL CATEGORIES ====================
    CategoryDefinition(
      name: 'Sound Level',
      domain: dSound,
      icon: Icons.volume_up,
      units: [
        UnitDefinition(name: 'Decibel', symbol: 'dB', factor: 1.0),
        UnitDefinition(name: 'Neper', symbol: 'Np', factor: math.ln10 / 20),
      ],
    ),

    CategoryDefinition(
      name: 'Audio Frequency',
      domain: dSound,
      icon: Icons.audiotrack,
      units: [
        UnitDefinition(name: 'Hertz', symbol: 'Hz', factor: 1.0),
        UnitDefinition(name: 'Kilohertz', symbol: 'kHz', factor: 0.001),
      ],
    ),

    CategoryDefinition(
      name: 'Wavelength',
      domain: dOpt,
      icon: Icons.waves,
      units: [
        UnitDefinition(name: 'Nanometer', symbol: 'nm', factor: 1.0),
        UnitDefinition(name: 'Micrometer', symbol: 'µm', factor: 0.001),
        UnitDefinition(name: 'Angstrom', symbol: 'Å', factor: 10.0),
      ],
    ),

    CategoryDefinition(
      name: 'Illuminance',
      domain: dOpt,
      icon: Icons.light_mode,
      units: [
        UnitDefinition(name: 'Lux', symbol: 'lx', factor: 1.0),
        UnitDefinition(name: 'Foot-candle', symbol: 'fc', factor: 0.09290304),
      ],
    ),

    CategoryDefinition(
      name: 'Luminous Intensity',
      domain: dOpt,
      icon: Icons.lightbulb,
      units: [
        UnitDefinition(name: 'Candela', symbol: 'cd', factor: 1.0),
        UnitDefinition(name: 'Millicandela', symbol: 'mcd', factor: 1000.0),
      ],
    ),

    CategoryDefinition(
      name: 'Luminous Flux',
      domain: dOpt,
      icon: Icons.flare,
      units: [
        UnitDefinition(name: 'Lumen', symbol: 'lm', factor: 1.0),
        UnitDefinition(name: 'Kilolumen', symbol: 'klm', factor: 0.001),
      ],
    ),

    CategoryDefinition(
      name: 'Radioactivity',
      domain: dRad,
      icon: Icons.warning,
      units: [
        UnitDefinition(name: 'Becquerel', symbol: 'Bq', factor: 1.0),
        UnitDefinition(name: 'Curie', symbol: 'Ci', factor: 1 / 3.7e10),
      ],
    ),

    CategoryDefinition(
      name: 'Absorbed Dose',
      domain: dRad,
      icon: Icons.shield,
      units: [
        UnitDefinition(name: 'Gray', symbol: 'Gy', factor: 1.0),
        UnitDefinition(name: 'Rad', symbol: 'rad', factor: 100.0),
      ],
    ),
    CategoryDefinition(
      name: 'Equivalent Dose',
      domain: dRad,
      icon: Icons.health_and_safety,
      units: [
        UnitDefinition(name: 'Sievert', symbol: 'Sv', factor: 1.0),
        UnitDefinition(name: 'Rem', symbol: 'rem', factor: 100.0),
      ],
    ),

    CategoryDefinition(
      name: 'Cooking Volume',
      domain: dPrac,
      icon: Icons.restaurant,
      units: [
        UnitDefinition(name: 'Cup', symbol: 'cup', factor: 1.0),
        UnitDefinition(name: 'Tablespoon', symbol: 'tbsp', factor: 16.0),
        UnitDefinition(name: 'Teaspoon', symbol: 'tsp', factor: 48.0),
        UnitDefinition(name: 'Milliliter', symbol: 'mL', factor: 236.5882365),
        UnitDefinition(name: 'Fluid Ounce', symbol: 'fl oz', factor: 8.0),
      ],
    ),

    CategoryDefinition(
      name: 'Cooking Mass',
      domain: dPrac,
      icon: Icons.kitchen,
      units: [
        UnitDefinition(name: 'Gram', symbol: 'g', factor: 1.0),
        UnitDefinition(name: 'Kilogram', symbol: 'kg', factor: 0.001),
        UnitDefinition(name: 'Ounce', symbol: 'oz', factor: 1 / 28.349523125),
        UnitDefinition(name: 'Pound', symbol: 'lb', factor: 1 / 453.59237),
      ],
    ),

    // Adult sizes, based on foot length plus 1.5 cm of toe room. Brands vary.
    CategoryDefinition(
      name: 'Shoe Size',
      domain: dPrac,
      icon: Icons.hiking,
      units: [
        UnitDefinition(name: 'Foot length', symbol: 'cm', factor: 1.0),
        _shoeSize('EU', 'EU', perCm: 1.5, offset: 0),
        _shoeSize('UK', 'UK', perCm: 3 / 2.54, offset: 25),
        _shoeSize('US Men', 'US M', perCm: 3 / 2.54, offset: 24),
        _shoeSize('US Women', 'US W', perCm: 3 / 2.54, offset: 22.5),
      ],
    ),
  ];

  static UnitDefinition _shoeSize(
    String name,
    String symbol, {
    required double perCm,
    required double offset,
  }) => UnitDefinition(
    name: name,
    symbol: symbol,
    toBase: (size) => (size + offset) / perCm - 1.5,
    fromBase: (cm) => (cm + 1.5) * perCm - offset,
  );
}
