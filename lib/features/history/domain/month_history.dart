/// Month by month history of what the person recorded: weight, water,
/// energy and workouts, with this month against the one before.
///
/// App rules, not from a source (also listed in Fontes e transparência):
/// * Averages count only the days with a record; a day without one is
///   unknown, never zero.
/// * Energy counts a day only when every item of it has kcal in its source
///   (the same rule as the day's summary).
/// * The comparison is with the whole previous calendar month.
library;

import 'package:trainforge/features/activity/domain/activity_repository.dart';
import 'package:trainforge/features/training_library/data/workout_log.dart';
import 'package:trainforge/features/activity/domain/activity_session.dart';
import 'package:trainforge/features/body/domain/body.dart';

/// The tabs of the history page.
enum HistoryTab { weight, measures, water, energy, workouts }

/// A calendar month.
class Month {
  final int year, month;
  const Month(this.year, this.month);
  factory Month.of(DateTime d) => Month(d.year, d.month);

  DateTime get first => DateTime(year, month);
  int get days => DateTime(year, month + 1, 0).day;
  Month get previous => Month.of(DateTime(year, month - 1));
  Month get next => Month.of(DateTime(year, month + 1));
  bool contains(DateTime d) => d.year == year && d.month == month;
  bool isAfter(Month other) =>
      year > other.year || (year == other.year && month > other.month);

  /// Days that already happened: all of a past month, up to today in the
  /// current one, none in a future month.
  int daysUntil(DateTime now) {
    final current = Month.of(now);
    if (isAfter(current)) return 0;
    return this == current ? now.day : days;
  }

  @override
  bool operator ==(Object other) =>
      other is Month && other.year == year && other.month == month;
  @override
  int get hashCode => Object.hash(year, month);
}

/// Average of the values, or null without any.
double? average(Iterable<num> values) {
  if (values.isEmpty) return null;
  var sum = 0.0;
  for (final v in values) {
    sum += v;
  }
  return sum / values.length;
}

/// Weigh-ins of the month, by day.
Map<int, double> weightDays(List<WeighIn> all, Month month) => {
  for (final w in all)
    if (month.contains(w.day)) w.day.day: w.kg,
};

/// One day of the food diary. Null fields are unknown (the day could not
/// be read or, for energy, not every item has kcal in its source).
class FoodDay {
  final int waterMl;
  final bool ate;
  final int? kcal;
  const FoodDay({this.waterMl = 0, this.ate = false, this.kcal});
}

/// The month of the diary: day -> what was recorded. Days that could not be
/// read are absent.
typedef FoodMonth = Map<int, FoodDay>;

/// What a month adds up to, for the cards on top of each tab.
class MonthStats {
  final double? weightKg;
  final int weighIns;
  final double? waterMl;
  final int waterDays, waterGoalDays;
  final double? kcal;
  final int kcalDays, foodDays;
  final int workoutDays, minutes;
  const MonthStats({
    this.weightKg,
    this.weighIns = 0,
    this.waterMl,
    this.waterDays = 0,
    this.waterGoalDays = 0,
    this.kcal,
    this.kcalDays = 0,
    this.foodDays = 0,
    this.workoutDays = 0,
    this.minutes = 0,
  });
}

/// Days of the month with a workout done (completed or partly done) and
/// the active minutes of the sessions that were not cancelled. The workouts
/// the person recorded on this phone count the same way.
({Set<int> days, int minutes}) workoutMonth(
  Iterable<ActivityDetail> sessions,
  Month month, [
  Iterable<WorkoutRecord> records = const [],
]) {
  final days = <int>{};
  var minutes = 0;
  for (final session in sessions) {
    final s = session.snapshot;
    final start = s.startedAt.toLocal();
    if (!month.contains(start)) continue;
    if (s.state == ActivityState.completed ||
        s.state == ActivityState.partial) {
      days.add(start.day);
    }
    if (s.state != ActivityState.cancelled) {
      minutes += (s.activeMilliseconds / 60000).round();
    }
  }
  for (final record in records) {
    if (!month.contains(record.at)) continue;
    days.add(record.at.day);
    minutes += record.minutes ?? 0;
  }
  return (days: days, minutes: minutes);
}

MonthStats monthStats({
  required Month month,
  required List<WeighIn> weighIns,
  FoodMonth? food,
  int? waterGoalMl,
  Iterable<ActivityDetail> sessions = const [],
}) {
  final weights = weightDays(weighIns, month);
  final water = [
    for (final d in food?.values ?? const <FoodDay>[])
      if (d.waterMl > 0) d.waterMl,
  ];
  final kcal = [
    for (final d in food?.values ?? const <FoodDay>[])
      if (d.kcal != null) d.kcal!,
  ];
  final workouts = workoutMonth(sessions, month);
  return MonthStats(
    weightKg: average(weights.values),
    weighIns: weights.length,
    waterMl: average(water),
    waterDays: water.length,
    waterGoalDays: waterGoalMl == null
        ? 0
        : water.where((ml) => ml >= waterGoalMl).length,
    kcal: average(kcal),
    kcalDays: kcal.length,
    foodDays: food?.values.where((d) => d.ate).length ?? 0,
    workoutDays: workouts.days.length,
    minutes: workouts.minutes,
  );
}
