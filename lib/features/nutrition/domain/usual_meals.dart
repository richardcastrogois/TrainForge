import 'day_meals.dart';
import 'nutrition.dart';
import '../../food_reference/domain/food_reference.dart';

/// A meal already recorded: its name (may be empty), time and foods.
class PastMeal {
  final String title;
  final DateTime at;
  final List<Json> entries;
  const PastMeal(this.title, this.at, this.entries);

  /// Energy, only when every food has an exact value in its source.
  double? get kcal => DayMeal(at, entries).kcal;
}

/// Reads the recorded meals in one pass, to repeat one of them.
abstract interface class MealHistory {
  /// Plates and loose records (grouped by time) since [since], newest first.
  Future<List<PastMeal>> mealsSince(DateTime since);

  /// The food of a past record as it is now; null when it is gone.
  Future<FoodReference?> knownFood(String id, String version);
}

/// A combination the person eats, with the amounts of the last time.
class UsualMeal {
  final int times;
  final PastMeal last;
  const UsualMeal(this.times, this.last);
}

/// Up to [limit] meals of one kind: the most repeated first, then the most
/// recent. The same foods count as the same meal, whatever the amounts.
/// Only what was recorded: the app does not judge or suggest here.
List<UsualMeal> usualMeals(
  Iterable<PastMeal> meals, {
  required String kind,
  required String Function(PastMeal meal) kindOf,
  int limit = 3,
}) {
  final groups = <String, List<PastMeal>>{};
  for (final meal in meals) {
    if (meal.entries.isEmpty || kindOf(meal) != kind) continue;
    final foods = {for (final e in meal.entries) '${e['foodId']}'}.toList()
      ..sort();
    (groups[foods.join('|')] ??= []).add(meal);
  }
  final result = [
    for (final same in groups.values)
      UsualMeal(same.length, same.reduce((a, b) => a.at.isAfter(b.at) ? a : b)),
  ];
  result.sort((a, b) {
    final times = b.times.compareTo(a.times);
    return times != 0 ? times : b.last.at.compareTo(a.last.at);
  });
  return result.take(limit).toList();
}

/// The last amount recorded of each food (quantity, unit), by food id.
Map<String, (String, String)> lastAmounts(Iterable<PastMeal> meals) {
  final sorted = meals.toList()..sort((a, b) => b.at.compareTo(a.at));
  final result = <String, (String, String)>{};
  for (final meal in sorted) {
    for (final e in meal.entries) {
      result.putIfAbsent(
        '${e['foodId']}',
        () => ('${e['quantity']}', '${e['unit']}'),
      );
    }
  }
  return result;
}
