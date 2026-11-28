import 'package:trainforge/features/history/domain/month_history.dart';
import 'package:trainforge/features/nutrition/domain/nutrition.dart';
import 'package:trainforge/features/nutrition/presentation/daily_summary_controller.dart'
    show dailyEnergy;
import 'package:trainforge/features/nutrition/presentation/hydration_card.dart'
    show waterFoodId;

/// Every entry of one day, all pages.
Future<List<Json>> dayEntries(
  NutritionRepository repository,
  DateTime day,
) async {
  final date = DateTime(day.year, day.month, day.day, 12);
  final items = <Json>[];
  String? cursor;
  do {
    final page = await repository.entries(
      localDay(date),
      offsetZone(date),
      cursor: cursor,
    );
    items.addAll(page.items.where((e) => e['deletedAt'] == null));
    cursor = page.cursor;
  } while (cursor != null);
  return items;
}

/// Reads the diary of the days of [month] that already happened. A day that
/// cannot be read is left out (unknown), never counted as empty.
Future<FoodMonth> loadFoodMonth(
  NutritionRepository repository,
  Month month,
  DateTime now,
) async {
  final days = await Future.wait([
    for (var n = 1; n <= month.daysUntil(now); n++)
      _day(repository, DateTime(month.year, month.month, n, 12)),
  ]);
  return {for (final (i, day) in days.indexed) i + 1: ?day};
}

Future<FoodDay?> _day(NutritionRepository repository, DateTime date) async {
  try {
    final items = await dayEntries(repository, date);
    var water = 0.0, ate = false;
    for (final item in items) {
      if (item['foodId'] == waterFoodId) {
        water += double.tryParse('${item['quantity']}') ?? 0;
      } else {
        ate = true;
      }
    }
    int? kcal;
    if (ate) {
      try {
        final text = dailyEnergy(
          await repository.summary(localDay(date), offsetZone(date)),
        );
        kcal = text == null
            ? null
            : double.tryParse(text.replaceAll(',', '.'))?.round();
      } catch (_) {
        kcal = null;
      }
    }
    return FoodDay(waterMl: water.round(), ate: ate, kcal: kcal);
  } catch (_) {
    return null;
  }
}
