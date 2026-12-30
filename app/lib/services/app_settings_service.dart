import 'dart:convert';

import 'package:app/core/engine.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/models/app_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loads, saves and changes [AppSettings], and stores memory variables.
class AppSettingsService extends ChangeNotifier {
  static const _settingsKey = 'app_settings_v1';
  static const _memoryKey = 'memory_variables';

  /// Where versions without a settings page kept the angle mode.
  static const _legacyAngleKey = 'angle_mode';

  static const memoryNames = [
    'A', 'B', 'C', 'D', 'E', 'F', 'X', 'Y', 'Z', 'M', 'Ans', //
  ];

  AppSettings _settings = const AppSettings();

  AppSettings get settings => _settings;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    _settings = const AppSettings();
    if (raw != null) {
      try {
        _settings = AppSettings.fromJson(raw);
      } catch (_) {
        // Unreadable settings are not worth failing to start over.
      }
    } else if (prefs.getString(_legacyAngleKey) == AngleMode.degrees.name) {
      _settings = _settings.copyWith(
        calculator: const CalculatorPreferences(
          defaultAngleMode: AngleMode.degrees,
        ),
      );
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

  /// Pages in navigation order: pinned, then favorites, then the rest.
  /// Settings can never be hidden.
  List<CalculatorPageId> visiblePages() {
    final pages = _settings.pages;
    final visible = pages.pageOrder.where(
      (page) =>
          page == CalculatorPageId.settings ||
          !pages.hiddenPages.contains(page),
    );
    int rank(CalculatorPageId page) => pages.pinnedPages.contains(page)
        ? 0
        : (pages.favoritePages.contains(page) ? 1 : 2);
    return [
      for (var r = 0; r <= 2; r++) ...visible.where((page) => rank(page) == r),
    ];
  }

  // --- Memory variables -----------------------------------------------------

  Future<void> clearAllMemory(EvaluationEngine engine) {
    engine.clearVariables();
    return saveMemory(engine);
  }

  String exportMemoryVariables(EvaluationEngine engine) => jsonEncode({
    for (final name in memoryNames)
      if (engine.getVariable(name) case NumberValue(:final value)) name: value,
  });

  /// Reads the output of [exportMemoryVariables]. Unknown names are ignored,
  /// so a bad file cannot shadow functions or constants.
  void importMemoryVariables(EvaluationEngine engine, String raw) {
    final parsed = jsonDecode(raw);
    if (parsed is! Map) {
      throw const FormatException('Invalid memory payload');
    }
    for (final MapEntry(:key, :value) in parsed.entries) {
      if (value is num && value.isFinite && memoryNames.contains(key)) {
        engine.setVariable(key as String, NumberValue(value.toDouble()));
      }
    }
  }

  Future<void> saveMemory(EvaluationEngine engine) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_memoryKey, exportMemoryVariables(engine));
  }

  Future<void> restoreMemory(EvaluationEngine engine) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      importMemoryVariables(engine, prefs.getString(_memoryKey) ?? '{}');
    } on FormatException {
      await prefs.remove(_memoryKey);
    }
  }

  // --- All data -------------------------------------------------------------

  /// Deletes everything the app has stored and resets the settings.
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
