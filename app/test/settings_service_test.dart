import 'dart:convert';

import 'package:app/core/engine.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/models/app_settings.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppSettingsService', () {
    late AppSettingsService service;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      service = AppSettingsService();
      await service.load();
    });

    test('persists and reloads calculator preferences', () async {
      await service.updateCalculator(
        (current) => current.copyWith(decimalPrecision: 12),
      );

      final reloaded = AppSettingsService();
      await reloaded.load();
      expect(reloaded.settings.calculator.decimalPrecision, 12);
    });

    test('page visibility and ordering', () async {
      await service.setPageEnabled(CalculatorPageId.matrix, false);
      await service.movePage(CalculatorPageId.settings, 0);
      final visible = service.visiblePages();

      expect(visible.contains(CalculatorPageId.matrix), false);
      expect(visible.contains(CalculatorPageId.settings), true);
      expect(visible.first, CalculatorPageId.settings);
    });

    test('exports and imports settings json', () async {
      await service.update(
        service.settings.copyWith(
          units: service.settings.units.copyWith(preferredCurrency: 'INR'),
        ),
      );
      final raw = service.exportSettingsJson();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      expect(decoded['units']['preferredCurrency'], 'INR');

      final importedService = AppSettingsService();
      await importedService.load();
      await importedService.importSettingsJson(raw);
      expect(importedService.settings.units.preferredCurrency, 'INR');
    });

    test('exports and imports memory variables', () async {
      final engine = EvaluationEngine();
      engine.setVariable('A', const NumberValue(99));
      final raw = service.exportMemoryVariables(engine);
      expect(raw.contains('"A":99'), true);

      engine.setVariable('A', const NumberValue(0));
      service.importMemoryVariables(engine, raw);
      final a = engine.getVariable('A') as NumberValue;
      expect(a.value, 99);
    });

    test(
      'a hidden page can be shown again, settings cannot be hidden',
      () async {
        await service.setPageEnabled(CalculatorPageId.matrix, false);
        await service.setPageEnabled(CalculatorPageId.matrix, true);
        await service.setPageEnabled(CalculatorPageId.settings, false);
        expect(service.settings.pages.hiddenPages, isEmpty);
      },
    );

    test('damaged saved memory is dropped, not fatal', () async {
      SharedPreferences.setMockInitialValues({});
      final engine = EvaluationEngine()..setVariable('A', const NumberValue(4));
      await service.saveMemory(engine);
      final prefs = await SharedPreferences.getInstance();
      final key = prefs.getKeys().single;
      await prefs.setString(key, '{broken');
      await service.restoreMemory(EvaluationEngine());
      expect(prefs.containsKey(key), isFalse);
    });

    test('keeps the angle unit of versions without settings', () async {
      for (final (saved, expected) in [
        ('degrees', AngleMode.degrees),
        ('radians', AngleMode.radians),
      ]) {
        SharedPreferences.setMockInitialValues({'angle_mode': saved});
        await service.load();
        expect(service.settings.calculator.defaultAngleMode, expected);
      }
    });

    test('missing and unknown values fall back to the defaults', () {
      final defaults = const AppSettings().toMap();
      expect(AppSettings.fromMap({}).toMap(), {
        ...defaults,
        'pages': PageManagementPreferences.defaults().toMap(),
      });
      final map = jsonDecode(const AppSettings().toJson()) as Map;
      for (final section in map.values) {
        for (final key in (section as Map).keys.toList()) {
          if (section[key] is String) section[key] = 'from the future';
        }
      }
      final read = AppSettings.fromMap(map.cast());
      expect(read.calculator.defaultAngleMode, AngleMode.radians);
      expect(read.calculator.defaultBaseMode, BaseMode.decimal);
      expect(read.units.defaultUnitSystem, UnitSystem.metric);
      expect(read.units.temperaturePreference, TemperaturePreference.celsius);
    });

    test('numbers are accepted as whole or decimal', () {
      final read = AppSettings.fromMap({
        'calculator': {'decimalPrecision': 6.0},
        'accessibility': {'textScale': 1},
        'display': {'fontScale': 1},
      });
      expect(read.calculator.decimalPrecision, 6);
    });
  });
}
