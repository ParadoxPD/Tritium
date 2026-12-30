import 'package:app/services/algebra_service.dart';
import 'package:app/services/date_time_service.dart';
import 'package:app/services/finance_service.dart';
import 'package:app/services/geometry_service.dart';
import 'package:app/services/health_fitness_service.dart';
import 'package:app/services/random_generator_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GeometryService', () {
    final service = GeometryService();

    test('circle calculations', () {
      expect(service.circleArea(2), closeTo(12.56637, 1e-4));
      expect(service.circleCircumference(2), closeTo(12.56637, 1e-4));
    });

    test('polygon area', () {
      final area = service.polygonArea([(0, 0), (4, 0), (4, 3), (0, 3)]);
      expect(area, 12);
    });
  });

  group('AlgebraService', () {
    final service = AlgebraService();

    test('fraction operations', () {
      const a = Fraction(1, 2);
      const b = Fraction(1, 3);
      expect(a.add(b).numerator, 5);
      expect(a.add(b).denominator, 6);
    });

    test('prime tools', () {
      expect(service.isPrime(97), true);
      expect(service.nthPrime(10), 29);
      expect(service.primeFactorization(84), {2: 2, 3: 1, 7: 1});
    });
  });

  group('RandomGeneratorService', () {
    final service = RandomGeneratorService();

    test('uuid v4 format', () {
      final uuid = service.generateUuidV4();
      expect(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ).hasMatch(uuid),
        true,
      );
    });
  });

  group('FinanceService', () {
    final service = FinanceService();

    test('loan payment', () {
      final payment = service.monthlyLoanPayment(
        principal: 100000,
        annualRatePercent: 6,
        termMonths: 360,
      );
      expect(payment, closeTo(599.55, 0.5));
    });

    test('currency conversion', () {
      final converted = service.convertCurrency(
        amount: 100,
        from: 'USD',
        to: 'EUR',
        snapshot: CurrencyRateSnapshot(
          baseCurrency: 'USD',
          updatedAt: DateTime(2026, 1, 1),
          rates: const {'USD': 1.0, 'EUR': 0.9},
        ),
      );
      expect(converted, 90);
    });
  });

  group('HealthFitnessService', () {
    final service = HealthFitnessService();

    test('BMI and category', () {
      final bmi = service.bmiMetric(weightKg: 70, heightCm: 175);
      expect(bmi, closeTo(22.86, 0.01));
      expect(service.bmiCategory(bmi), 'Normal');
    });

    test('heart rate zones', () {
      final zones = service.heartRateZones(age: 30, restingHeartRate: 60);
      expect(zones[1], isNotNull);
      expect(zones[5], isNotNull);
    });
  });

  group('DateTimeService', () {
    final service = DateTimeService();

    test('date difference', () {
      final diff = service.dateDifference(
        DateTime(2025, 1, 1),
        DateTime(2026, 1, 1),
      );
      expect(diff.totalDays, 365);
      expect(diff.years, 1);
    });

    test('business day addition', () {
      final result = service.addBusinessDays(DateTime(2026, 3, 27), 1);
      expect(result.weekday, DateTime.monday);
    });
  });
}
