import 'dart:convert';

import 'package:app/core/engine.dart';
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
  });
}
