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
  if (repository is DiaryDays) {
    final key = localDay(date);
    final days = await (repository as DiaryDays).diaryDays([
      (key, offsetZone(date)),
    ]);
    return [...?days[key]?.entries.where((e) => e['deletedAt'] == null)];
  }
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
  final dates = [
    for (var n = 1; n <= month.daysUntil(now); n++)
      DateTime(month.year, month.month, n, 12),
  ];
  if (repository is DiaryDays) {
    // The whole month in one read of the diary.
    try {
      final days = await (repository as DiaryDays).diaryDays([
        for (final d in dates) (localDay(d), offsetZone(d)),
      ]);
      return {
        for (final d in dates)
          if (days[localDay(d)] case final day?)
            d.day: _foodDay(
              day.entries.where((e) => e['deletedAt'] == null),
              day.summary,
            ),
      };
    } catch (_) {
      return {};
    }
  }
  final days = await Future.wait([for (final d in dates) _day(repository, d)]);
  return {for (final (i, day) in days.indexed) i + 1: ?day};
}

Future<FoodDay?> _day(NutritionRepository repository, DateTime date) async {
  try {
    final items = await dayEntries(repository, date);
    Json? summary;
    if (items.any((e) => e['foodId'] != waterFoodId)) {
      try {
        summary = await repository.summary(localDay(date), offsetZone(date));
      } catch (_) {
        summary = null;
      }
    }
    return _foodDay(items, summary);
  } catch (_) {
    return null;
  }
}

/// Water, whether anything was eaten and the day's kcal (from the summary,
/// only when something was eaten).
FoodDay _foodDay(Iterable<Json> items, Json? summary) {
  var water = 0.0, ate = false;
  for (final item in items) {
    if (item['foodId'] == waterFoodId) {
      water += double.tryParse('${item['quantity']}') ?? 0;
    } else {
      ate = true;
    }
  }
  int? kcal;
  if (ate && summary != null) {
    try {
      final text = dailyEnergy(summary);
      kcal = text == null
          ? null
          : double.tryParse(text.replaceAll(',', '.'))?.round();
    } catch (_) {
      kcal = null;
    }
  }
  return FoodDay(waterMl: water.round(), ate: ate, kcal: kcal);
}
