import 'package:app/core/number_format.dart';
import 'package:app/core/unit_data.dart';
import 'package:app/models/unit_models.dart';
import 'package:flutter/material.dart';

/// State of the unit converter: category, units, input and result.
///
/// [inputController] is the single source of the input text, so a swap or a
/// new category is always reflected in the text field.
class ConversionService extends ChangeNotifier {
  static const _format = NumberFormatOptions(significantDigits: 10);

  final TextEditingController inputController = TextEditingController();

  late CategoryDefinition _category;
  late UnitDefinition _fromUnit;
  late UnitDefinition _toUnit;
  String _output = '';

  ConversionService() {
    _selectCategory(UnitData.categories.first);
  }

  CategoryDefinition get currentCategory => _category;
  UnitDefinition get fromUnit => _fromUnit;
  UnitDefinition get toUnit => _toUnit;
  String get input => inputController.text;

  /// The result, or a short message when [input] cannot be converted.
  String get output => _output;

  void setCategory(CategoryDefinition category) {
    _selectCategory(category);
    inputController.clear();
    _update();
  }

  void _selectCategory(CategoryDefinition category) {
    _category = category;
    _fromUnit = category.units.first;
    _toUnit = category.units.length > 1 ? category.units[1] : _fromUnit;
  }

  void updateUnits({UnitDefinition? from, UnitDefinition? to}) {
    _fromUnit = from ?? _fromUnit;
    _toUnit = to ?? _toUnit;
    _update();
  }

  /// Replaces the input and converts it.
  void convert(String input) {
    if (inputController.text != input) {
      inputController.value = TextEditingValue(
        text: input,
        selection: TextSelection.collapsed(offset: input.length),
      );
    }
    _update();
  }

  /// Exchanges the units; the current result becomes the new input.
  void swap() {
    final result = _convertInput();
    final previousFrom = _fromUnit;
    _fromUnit = _toUnit;
    _toUnit = previousFrom;
    // Without grouping or rounding to `_format`, to keep the value intact.
    convert(result == null ? input : formatNumber(result));
  }

  void _update() {
    final value = _parse(input);
    if (value == null) {
      _output = input.trim().isEmpty ? '' : 'Invalid number';
    } else {
      final result = _convertInput();
      _output = result == null ? 'Not possible' : formatNumber(result, _format);
    }
    notifyListeners();
  }

  /// The converted input, or null when there is no meaningful result.
  double? _convertInput() {
    final value = _parse(input);
    if (value == null) return null;
    final base = _fromUnit.convertToBase(value);
    final minimum = _category.minimum;
    // Allow for rounding: -273.15 °C must still count as absolute zero.
    if (minimum != null && base < minimum - 1e-9) return null;
    final result = _toUnit.convertFromBase(base);
    return result.isFinite ? result : null;
  }

  static double? _parse(String text) {
    final value = double.tryParse(text.trim().replaceAll(',', ''));
    return value != null && value.isFinite ? value : null;
  }

  @override
  void dispose() {
    inputController.dispose();
    super.dispose();
  }
}
