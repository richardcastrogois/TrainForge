import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/history/domain/month_history.dart';
import 'package:trainforge/features/history/presentation/history_page.dart';
import 'package:trainforge/features/training_library/data/workout_log.dart';
import 'package:trainforge/features/training_library/presentation/training_library_page.dart'
    show trainingLabel;
import 'package:trainforge/shared/widgets/shell_labels.dart';
import 'package:trainforge/features/activity/domain/activity_repository.dart';
import 'package:trainforge/features/activity/domain/activity_session.dart';
import 'package:trainforge/features/nutrition/domain/nutrition.dart';
import 'package:trainforge/features/nutrition/presentation/daily_summary_controller.dart';
import 'package:trainforge/features/nutrition/presentation/hydration_card.dart'
    show waterFoodId;
import 'package:trainforge/shared/widgets/evolution_preview.dart';

/// What the food diary holds for one day: a meal (any food that is not
/// water) and the water drunk, in ml (1 g of water ≈ 1 ml).
class DiaryDay {
  final bool ate;
  final int waterMl;
  const DiaryDay({this.ate = false, this.waterMl = 0});
}

/// Reads the diary of every day of the current month up to today. A day that
/// cannot be read is left out (unknown), never counted as empty.
Future<Map<int, DiaryDay>> loadDiaryMonth(
  NutritionRepository repository,
  DateTime now,
) async {
  final days = <int, DiaryDay>{};
  if (repository is DiaryDays) {
    // The whole month in one read of the diary (one read per day and page
    // made opening Evolução slow).
    try {
      final read = await (repository as DiaryDays).diaryDays([
        for (var n = 1; n <= now.day; n++)
          (
            localDay(DateTime(now.year, now.month, n, 12)),
            offsetZone(DateTime(now.year, now.month, n, 12)),
          ),
      ]);
      for (var n = 1; n <= now.day; n++) {
        final day = read[localDay(DateTime(now.year, now.month, n, 12))];
        if (day == null) continue;
        var ate = false, water = 0.0;
        for (final item in day.entries) {
          if (item['deletedAt'] != null) continue;
          if (item['foodId'] == waterFoodId) {
            water += double.tryParse('${item['quantity']}') ?? 0;
          } else {
            ate = true;
          }
        }
        days[n] = DiaryDay(ate: ate, waterMl: water.round());
      }
    } catch (_) {
      // Unreadable: every day stays unknown.
    }
    return days;
  }
  for (var n = 1; n <= now.day; n++) {
    final date = DateTime(now.year, now.month, n, 12);
    var ate = false, water = 0.0;
    String? cursor;
    try {
      do {
        final page = await repository.entries(
          localDay(date),
          offsetZone(date),
          cursor: cursor,
        );
        for (final item in page.items) {
          if (item['deletedAt'] != null) continue;
          if (item['foodId'] == waterFoodId) {
            water += double.tryParse('${item['quantity']}') ?? 0;
          } else {
            ate = true;
          }
        }
        cursor = page.cursor;
      } while (cursor != null);
    } catch (_) {
      continue;
    }
    days[n] = DiaryDay(ate: ate, waterMl: water.round());
  }
  return days;
}

/// Energy of today from the diary summary, only when it is complete.
Future<int?> loadKcalToday(NutritionRepository repository, DateTime now) async {
  try {
    final text = dailyEnergy(
      await repository.summary(localDay(now), offsetZone(now)),
    );
    return text == null
        ? null
        : double.tryParse(text.replaceAll(',', '.'))?.round();
  } catch (_) {
    return null;
  }
}

/// Turns real records into what Evolução shows. Everything counts within the
/// current month, the same span as the consistency grid.
///
/// * A day scores a third for each of: a workout done (completed or partly
///   done), a meal recorded and water recorded. All three = full green.
/// * The streak counts days in a row with something recorded, ending today
///   (or yesterday, while today is still empty).
/// * Water has no goal yet, so its card shows the amount without a level.
EvolutionData buildEvolution({
  required Iterable<ActivityDetail> sessions,
  required DateTime now,
  Map<int, DiaryDay>? diary,
  int? kcal,
  Iterable<WorkoutRecord> workouts = const [],
}) {
  var sets = 0;
  for (final session in sessions) {
    final s = session.snapshot, start = s.startedAt.toLocal();
    if (Month.of(now).contains(start) && s.state != ActivityState.cancelled) {
      sets += s.sets.length;
    }
  }
  final month = workoutMonth(sessions, Month.of(now), workouts);
  final trained = month.days, minutes = month.minutes;
  final scores = <int, double>{};
  for (var n = 1; n <= now.day; n++) {
    final day = diary?[n];
    final parts = [
      trained.contains(n),
      day?.ate ?? false,
      (day?.waterMl ?? 0) > 0,
    ].where((done) => done).length;
    scores[n] = parts / 3;
  }
  var streak = 0;
  var n = (scores[now.day] ?? 0) > 0 ? now.day : now.day - 1;
  for (; n >= 1 && (scores[n] ?? 0) > 0; n--) {
    streak++;
  }
  final anything = scores.values.any((v) => v > 0);
  return EvolutionData(
    streakDays: streak,
    minutes: minutes,
    sets: sets,
    kcal: kcal,
    waterMl: diary?[now.day]?.waterMl,
    // Before any record the grid keeps its preview.
    dayScores: anything ? scores : null,
  );
}

/// Evolução's dashboard fed with real records: workouts from the loaded
/// feed, meals, water and energy read from the diary of this month.
class EvolutionBoard extends StatefulWidget {
  final List<ActivityDetail> sessions;
  final NutritionRepository? nutrition;
  final DateTime Function() now;

  /// Shown under the month (the body card).
  final Widget? body;

  /// Opens a day of the food diary (from the history).
  final void Function(DateTime day)? openDay;
  const EvolutionBoard({
    super.key,
    required this.sessions,
    required this.nutrition,
    this.now = DateTime.now,
    this.body,
    this.openDay,
  });

  @override
  State<EvolutionBoard> createState() => _EvolutionBoardState();
}

class _EvolutionBoardState extends State<EvolutionBoard> {
  Map<int, DiaryDay>? diary;
  int? kcal;

  @override
  void initState() {
    super.initState();
    _diary?.addListener(load);
    load();
  }

  /// A record saved or deleted anywhere shows here too.
  Listenable? get _diary {
    final nutrition = widget.nutrition;
    return nutrition is DiaryChanges
        ? (nutrition as DiaryChanges).diaryChanged
        : null;
  }

  @override
  void dispose() {
    _diary?.removeListener(load);
    super.dispose();
  }

  Future<void> load() async {
    final repository = widget.nutrition;
    if (repository == null) return;
    final now = widget.now();
    final days = await loadDiaryMonth(repository, now);
    final energy = await loadKcalToday(repository, now);
    if (!mounted) return;
    setState(() {
      diary = days;
      kcal = energy;
    });
  }

  @override
  Widget build(BuildContext context) {
    final workouts =
        WorkoutScope.maybeOf(context)?.records ?? const <WorkoutRecord>[];
    void history(HistoryTab tab) => openHistory(
      context,
      tab: tab,
      nutrition: widget.nutrition,
      sessions: widget.sessions,
      openDay: widget.openDay,
    );
    final preview = EvolutionPreview(
      now: widget.now,
      body: widget.body,
      onHistory: history,
      data: buildEvolution(
        sessions: widget.sessions,
        now: widget.now(),
        diary: diary,
        kcal: kcal,
        workouts: workouts,
      ),
    );
    final recent = recentWorkouts(widget.sessions, workouts);
    if (recent.isEmpty) return preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        preview,
        _Recent(recent, onAll: () => history(HistoryTab.workouts)),
      ],
    );
  }
}

/// One workout done, whatever its origin.
typedef DoneWorkout = ({
  DateTime at,
  String name,
  int? minutes,
  WorkoutEffort? effort,
  WorkoutRecord? record,
});

/// Workouts done, newest first: the ones recorded on this phone and the
/// finished sessions of the account.
List<DoneWorkout> doneWorkouts(
  Iterable<ActivityDetail> sessions,
  Iterable<WorkoutRecord> records,
) => [
  for (final r in records)
    (at: r.at, name: r.name, minutes: r.minutes, effort: r.effort, record: r),
  for (final s in sessions)
    if (s.snapshot.state == ActivityState.completed ||
        s.snapshot.state == ActivityState.partial)
      (
        at: s.snapshot.startedAt.toLocal(),
        name: s.title,
        minutes: (s.snapshot.activeMilliseconds / 60000).round(),
        effort: null,
        record: null,
      ),
]..sort((a, b) => b.at.compareTo(a.at));

/// The three most recent (the rest is in the history).
List<DoneWorkout> recentWorkouts(
  Iterable<ActivityDetail> sessions,
  Iterable<WorkoutRecord> records,
) => doneWorkouts(sessions, records).take(3).toList();

class _Recent extends StatelessWidget {
  final List<DoneWorkout> items;
  final VoidCallback onAll;
  const _Recent(this.items, {required this.onAll});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text(
        shellLabel(context, 'workoutsRecent'),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
      for (final item in items) DoneWorkoutRow(item),
      OutlinedButton.icon(
        onPressed: onAll,
        icon: const Icon(Icons.calendar_month_outlined),
        label: Text(shellLabel(context, 'workoutsAll')),
      ),
    ],
  );
}

/// Name, day, minutes and effort of a workout done.
class DoneWorkoutRow extends StatelessWidget {
  final DoneWorkout item;
  final VoidCallback? onDelete;
  const DoneWorkoutRow(this.item, {super.key, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final day = DateFormat.MMMEd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(item.at);
    final record = item.record;
    return Material(
      color: context.tf.surface,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(18)),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(14, 2, 6, 2),
        leading: CircleAvatar(
          backgroundColor: context.tf.soft,
          child: Icon(Icons.fitness_center, color: context.tf.primary),
        ),
        title: Text(
          item.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          [
            day,
            if (item.minutes != null) '${item.minutes} min',
            if (record != null && record.done.isNotEmpty)
              '${record.done.length}/${record.exercises}',
            if (item.effort != null)
              trainingLabel(context, item.effort!.name).toLowerCase(),
          ].join(' · '),
        ),
        trailing: onDelete == null
            ? null
            : IconButton(
                tooltip: shellLabel(context, 'historyDelete'),
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
              ),
      ),
    );
  }
}
