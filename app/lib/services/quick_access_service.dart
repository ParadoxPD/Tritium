import 'package:app/services/finance_service.dart';

class QuickAccessService {
  final List<String> _recent = [];
  final Set<String> _favorites = {};
  final Set<String> _pinned = {};

  List<String> get recent => List.unmodifiable(_recent);

  List<String> get favorites => _favorites.toList()..sort();

  List<String> get pinned => _pinned.toList()..sort();

  void markUsed(String calculatorId, {int maxRecent = 12}) {
    _recent.remove(calculatorId);
    _recent.insert(0, calculatorId);
    if (_recent.length > maxRecent) {
      _recent.removeRange(maxRecent, _recent.length);
    }
  }

  void toggleFavorite(String calculatorId) {
    if (!_favorites.remove(calculatorId)) {
      _favorites.add(calculatorId);
    }
  }

  void togglePinned(String calculatorId) {
    if (!_pinned.remove(calculatorId)) {
      _pinned.add(calculatorId);
    }
  }

  List<String> search(List<String> allCalculatorNames, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return List.from(allCalculatorNames);
    return allCalculatorNames
        .where((name) => name.toLowerCase().contains(q))
        .toList();
  }
}

class MiniCalculatorCore {
  double memory = 0;

  void memoryAdd(double value) => memory += value;

  void memorySubtract(double value) => memory -= value;

  void memoryClear() => memory = 0;

  double compute(double a, double b, String op) {
    switch (op) {
      case '+':
        return a + b;
      case '-':
        return a - b;
      case '*':
      case '×':
        return a * b;
      case '/':
      case '÷':
        if (b == 0) throw ArgumentError('Division by zero');
        return a / b;
      default:
        throw ArgumentError('Unsupported operation: $op');
    }
  }
}

class WidgetConversionCore {
  static const Map<String, double> _lengthInMeters = {
    'mm': 0.001,
    'cm': 0.01,
    'm': 1,
    'km': 1000,
    'in': 0.0254,
    'ft': 0.3048,
    'yd': 0.9144,
    'mi': 1609.344,
  };

  static const Map<String, double> _weightInKg = {
    'mg': 0.000001,
    'g': 0.001,
    'kg': 1,
    'lb': 0.45359237,
    'oz': 0.028349523125,
  };

  double convertLength(double value, String from, String to) {
    final fromFactor = _lengthInMeters[from];
    final toFactor = _lengthInMeters[to];
    if (fromFactor == null || toFactor == null) {
      throw ArgumentError('Unsupported length unit conversion');
    }
    return value * fromFactor / toFactor;
  }

  double convertWeight(double value, String from, String to) {
    final fromFactor = _weightInKg[from];
    final toFactor = _weightInKg[to];
    if (fromFactor == null || toFactor == null) {
      throw ArgumentError('Unsupported weight unit conversion');
    }
    return value * fromFactor / toFactor;
  }

  double convertTemperature(double value, String from, String to) {
    final celsius = switch (from.toUpperCase()) {
      'C' => value,
      'F' => (value - 32) * 5 / 9,
      'K' => value - 273.15,
      _ => throw ArgumentError('Unsupported source temperature unit'),
    };

    return switch (to.toUpperCase()) {
      'C' => celsius,
      'F' => celsius * 9 / 5 + 32,
      'K' => celsius + 273.15,
      _ => throw ArgumentError('Unsupported target temperature unit'),
    };
  }
}

class WidgetCurrencyCore {
  final FinanceService financeService;

  WidgetCurrencyCore(this.financeService);

  double convert(
    double amount,
    String from,
    String to,
    CurrencyRateSnapshot snapshot,
  ) {
    return financeService.convertCurrency(
      amount: amount,
      from: from,
      to: to,
      snapshot: snapshot,
    );
  }
}
