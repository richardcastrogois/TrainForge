import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/features/body/domain/body.dart';
import 'package:trainforge/features/history/domain/month_history.dart';

void main() {
  test('months go back and forward and know their past days', () {
    const nov = Month(2026, 11);
    expect(nov.days, 30);
    expect(nov.previous, const Month(2026, 10));
    expect(const Month(2026, 1).previous, const Month(2025, 12));
    expect(nov.next, const Month(2026, 12));
    final now = DateTime(2026, 11, 28, 16);
    expect(nov.daysUntil(now), 28);
    expect(const Month(2026, 10).daysUntil(now), 31);
    expect(const Month(2026, 12).daysUntil(now), 0);
  });

  test('averages count only days with a record', () {
    final weighIns = [
      WeighIn(DateTime(2026, 10, 30), 71),
      WeighIn(DateTime(2026, 11, 2), 70),
      WeighIn(DateTime(2026, 11, 20), 69),
    ];
    const nov = Month(2026, 11);
    expect(weightDays(weighIns, nov), {2: 70.0, 20: 69.0});
    final stats = monthStats(
      month: nov,
      weighIns: weighIns,
      waterGoalMl: 1600,
      food: {
        1: const FoodDay(waterMl: 1600, ate: true, kcal: 2000),
        2: const FoodDay(waterMl: 800, ate: true),
        // Read but nothing recorded: not a zero in the averages.
        3: const FoodDay(),
      },
    );
    expect(stats.weightKg, 69.5);
    expect(stats.weighIns, 2);
    expect(stats.waterMl, 1200);
    expect(stats.waterDays, 2);
    expect(stats.waterGoalDays, 1);
    // Day 2 has an item without kcal in its source: left out.
    expect(stats.kcal, 2000);
    expect(stats.kcalDays, 1);
    expect(stats.foodDays, 2);
    expect(average(const <num>[]), isNull);
  });
}
