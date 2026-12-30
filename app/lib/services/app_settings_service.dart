import 'dart:convert';

import 'package:app/core/engine.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/models/app_settings.dart';
import 'package:app/repositories/function_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettingsService extends ChangeNotifier {
  static const _settingsKey = 'app_settings_v1';

  AppSettings _settings = const AppSettings();

  AppSettings get settings => _settings;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null) {
      _settings = const AppSettings();
      return;
    }
    try {
      _settings = AppSettings.fromJson(raw);
    } catch (_) {
      _settings = const AppSettings();
    }
    notifyListeners();
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, _settings.toJson());
  }

  Future<void> update(AppSettings updated) async {
    _settings = updated;
    await save();
    notifyListeners();
  }

  Future<void> resetToDefaults() async {
    _settings = const AppSettings();
    await save();
    notifyListeners();
  }

  Future<void> updateCalculator(
    CalculatorPreferences Function(CalculatorPreferences current) updater,
  ) async {
    await update(_settings.copyWith(calculator: updater(_settings.calculator)));
  }

  Future<void> updateDisplay(
    DisplayPreferences Function(DisplayPreferences current) updater,
  ) async {
    await update(_settings.copyWith(display: updater(_settings.display)));
  }

  Future<void> updateInput(
    InputPreferences Function(InputPreferences current) updater,
  ) async {
    await update(_settings.copyWith(input: updater(_settings.input)));
  }

  Future<void> updateUnits(
    UnitPreferences Function(UnitPreferences current) updater,
  ) async {
    await update(_settings.copyWith(units: updater(_settings.units)));
  }

  Future<void> updateDeveloper(
    DeveloperPreferences Function(DeveloperPreferences current) updater,
  ) async {
    await update(_settings.copyWith(developer: updater(_settings.developer)));
  }

  Future<void> updateAccessibility(
    AccessibilityPreferences Function(AccessibilityPreferences current) updater,
  ) async {
    await update(
      _settings.copyWith(accessibility: updater(_settings.accessibility)),
    );
  }

  Future<void> movePage(CalculatorPageId page, int targetIndex) async {
    final order = List<CalculatorPageId>.from(_settings.pages.pageOrder);
    final currentIndex = order.indexOf(page);
    if (currentIndex < 0) return;
    order.removeAt(currentIndex);
    final clamped = targetIndex.clamp(0, order.length);
    order.insert(clamped, page);
    await update(
      _settings.copyWith(pages: _settings.pages.copyWith(pageOrder: order)),
    );
  }

  Future<void> setPageEnabled(CalculatorPageId page, bool enabled) async {
    if (page == CalculatorPageId.settings) {
      return;
    }
    final hidden = Set<CalculatorPageId>.from(_settings.pages.hiddenPages);
    if (enabled) {
      hidden.remove(page);
    } else {
      hidden.add(page);
    }
    await update(
      _settings.copyWith(pages: _settings.pages.copyWith(hiddenPages: hidden)),
    );
  }

  Future<void> toggleFavoritePage(CalculatorPageId page) async {
    final favorites = Set<CalculatorPageId>.from(_settings.pages.favoritePages);
    if (!favorites.remove(page)) {
      favorites.add(page);
    }
    await update(
      _settings.copyWith(
        pages: _settings.pages.copyWith(favoritePages: favorites),
      ),
    );
  }

  Future<void> togglePinnedPage(CalculatorPageId page) async {
    final pinned = Set<CalculatorPageId>.from(_settings.pages.pinnedPages);
    if (!pinned.remove(page)) {
      pinned.add(page);
    }
    await update(
      _settings.copyWith(pages: _settings.pages.copyWith(pinnedPages: pinned)),
    );
  }

  List<CalculatorPageId> visiblePages() {
    final hidden = _settings.pages.hiddenPages;
    final ordered = <CalculatorPageId>[];
    for (final page in _settings.pages.pageOrder) {
      if (page == CalculatorPageId.settings || !hidden.contains(page)) {
        ordered.add(page);
      }
    }
    if (!ordered.contains(CalculatorPageId.settings)) {
      ordered.add(CalculatorPageId.settings);
    }
    return ordered;
  }

  Future<void> clearAllMemory(EvaluationEngine engine) async {
    const names = ['A', 'B', 'C', 'D', 'E', 'F', 'X', 'Y', 'Z', 'M', 'Ans'];
    for (final name in names) {
      engine.setVariable(name, const NumberValue(0));
    }
  }

  String exportMemoryVariables(EvaluationEngine engine) {
    const names = ['A', 'B', 'C', 'D', 'E', 'F', 'X', 'Y', 'Z', 'M', 'Ans'];
    final data = <String, dynamic>{};
    for (final name in names) {
      final value = engine.getVariable(name);
      if (value is NumberValue) {
        data[name] = value.value;
      } else if (value != null) {
        data[name] = value.toDisplayString();
      }
    }
    return jsonEncode(data);
  }

  void importMemoryVariables(EvaluationEngine engine, String raw) {
    final parsed = jsonDecode(raw);
    if (parsed is! Map) {
      throw const FormatException('Invalid memory payload');
    }
    for (final entry in parsed.entries) {
      final key = entry.key.toString();
      final value = entry.value;
      if (value is num) {
        engine.setVariable(key, NumberValue(value.toDouble()));
      }
    }
  }

  Future<void> clearCalculationHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('calculation_history');
  }

  Future<void> clearCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    for (final key in keys) {
      if (key.startsWith('cache_') || key.startsWith('currency_cache_')) {
        await prefs.remove(key);
      }
    }
  }

  Future<void> clearCustomFunctions(FunctionRepository repository) async {
    await repository.clear();
  }

  Future<void> clearAllAppData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    _settings = const AppSettings();
    notifyListeners();
  }

  String exportSettingsJson() => _settings.toJson();

  Future<void> importSettingsJson(String raw) async {
    final imported = AppSettings.fromJson(raw);
    await update(imported);
  }
}
