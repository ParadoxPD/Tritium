import 'package:app/services/finance_service.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Recently used, favorite and pinned calculators, kept across restarts.
class QuickAccessService extends ChangeNotifier {
  static const _recentKey = 'quick_access_recent';
  static const _favoritesKey = 'quick_access_favorites';
  static const _pinnedKey = 'quick_access_pinned';

  List<String> _recent = [];
  Set<String> _favorites = {};
  Set<String> _pinned = {};

  /// Most recently used first.
  List<String> get recent => List.unmodifiable(_recent);

  List<String> get favorites => _favorites.toList()..sort();

  List<String> get pinned => _pinned.toList()..sort();

  bool isFavorite(String calculatorId) => _favorites.contains(calculatorId);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _recent = [...?prefs.getStringList(_recentKey)];
    _favorites = {...?prefs.getStringList(_favoritesKey)};
    _pinned = {...?prefs.getStringList(_pinnedKey)};
    notifyListeners();
  }

  Future<void> markUsed(String calculatorId, {int maxRecent = 12}) {
    _recent = [
      calculatorId,
      ..._recent.where((id) => id != calculatorId),
    ].take(maxRecent).toList();
    return _save();
  }

  Future<void> toggleFavorite(String calculatorId) {
    if (!_favorites.remove(calculatorId)) _favorites.add(calculatorId);
    return _save();
  }

  Future<void> togglePinned(String calculatorId) {
    if (!_pinned.remove(calculatorId)) _pinned.add(calculatorId);
    return _save();
  }

  List<String> search(List<String> allCalculatorNames, String query) {
    final q = query.trim().toLowerCase();
    return [
      for (final name in allCalculatorNames)
        if (name.toLowerCase().contains(q)) name,
    ];
  }

  Future<void> _save() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentKey, _recent);
    await prefs.setStringList(_favoritesKey, favorites);
    await prefs.setStringList(_pinnedKey, pinned);
  }
}

/// Four-function arithmetic with memory, for a home-screen widget.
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

/// Common unit conversions, for a home-screen widget.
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

/// Currency conversion, for a home-screen widget.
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
