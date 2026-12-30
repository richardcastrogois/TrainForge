import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:trainforge/features/nutrition/data/nutrition_local_store.dart';
import 'package:trainforge/features/nutrition/domain/nutrition.dart';

import 'training_library.dart';

/// How the person felt it; optional.
enum WorkoutEffort { light, good, hard }

/// A workout the person says they did. It is a record, not a prescription:
/// nothing here is computed or suggested by the app.
class WorkoutRecord {
  final String id, sessionId, name;
  final DateTime at;

  /// As told by the person; null when they did not say.
  final int? minutes;
  final WorkoutEffort? effort;

  /// Positions (from 0) of the exercises marked as done; empty when the
  /// person marked none and only said the workout was done.
  final Set<int> done;
  final int exercises;
  const WorkoutRecord({
    required this.id,
    required this.sessionId,
    required this.name,
    required this.at,
    required this.done,
    required this.exercises,
    this.minutes,
    this.effort,
  });

  Json toJson() => {
    'id': id,
    'sessionId': sessionId,
    'name': name,
    'at': at.toUtc().toIso8601String(),
    'minutes': minutes,
    'effort': effort?.name,
    'done': done.toList()..sort(),
    'exercises': exercises,
  };

  static WorkoutRecord? fromJson(Json j) {
    try {
      return WorkoutRecord(
        id: j['id'] as String,
        sessionId: j['sessionId'] as String,
        name: j['name'] as String,
        at: DateTime.parse(j['at'] as String).toLocal(),
        minutes: j['minutes'] as int?,
        effort: WorkoutEffort.values.asNameMap()[j['effort']],
        done: {for (final n in j['done'] as List) n as int},
        exercises: j['exercises'] as int,
      );
    } catch (_) {
      return null; // One unreadable row does not hide the others.
    }
  }
}

/// What is being done now: which exercises are marked. [id] is the identity
/// of the attempt and becomes the record's, so finishing twice keeps one.
class WorkoutDraft {
  final String id;
  final Set<int> done;
  const WorkoutDraft(this.id, this.done);
  WorkoutDraft.start() : id = mutationKey(), done = const {};
}

/// The workouts done, only on this phone: the server has no place for a free
/// session yet. They live in the account's encrypted diary, marked "local"
/// and never queued to be sent, so the device copy ("Baixar meus dados") and
/// the account's erasure already include them.
class WorkoutLog extends ChangeNotifier {
  static const _record = 'workout', _draft = 'workout_draft';
  final NutritionLocalStore store;
  final DateTime Function() now;
  WorkoutLog(this.store, {this.now = DateTime.now});

  List<WorkoutRecord> records = const [];
  bool _disposed = false;

  Future<void> load() async {
    try {
      final rows = await store.resources(_record);
      if (_disposed) return;
      records = [for (final r in rows) ?WorkoutRecord.fromJson(r)]
        ..sort((a, b) => b.at.compareTo(a.at));
      notifyListeners();
    } catch (_) {
      // The diary could not be opened: the pages keep what they had.
    }
  }

  /// Today's marks of a session, or a new attempt.
  Future<WorkoutDraft> draft(TrainingSession session) async {
    try {
      final row = await store.resource(_draft, session.id);
      if (row != null &&
          DateUtils.isSameDay(
            DateTime.parse(row['at'] as String).toLocal(),
            now(),
          )) {
        return WorkoutDraft(row['id'] as String, {
          for (final n in row['done'] as List)
            if (n as int < session.exercises.length) n,
        });
      }
    } catch (_) {}
    return WorkoutDraft.start();
  }

  Future<void> mark(TrainingSession session, WorkoutDraft draft) =>
      store.transaction(
        (tx) => NutritionLocalStore.put(tx, _draft, session.id, {
          'id': draft.id,
          'at': now().toUtc().toIso8601String(),
          'done': draft.done.toList()..sort(),
        }, state: 'local'),
      );

  /// Keeps the workout and ends its marks together.
  Future<void> finish(WorkoutRecord record) async {
    await store.transaction((tx) async {
      await NutritionLocalStore.put(
        tx,
        _record,
        record.id,
        record.toJson(),
        state: 'local',
      );
      await tx.delete(
        'resources',
        where: 'entity=? AND id=?',
        whereArgs: [_draft, record.sessionId],
      );
    });
    await load();
  }

  /// Puts back a record deleted by mistake, as it was.
  Future<void> restore(WorkoutRecord record) async {
    await store.transaction(
      (tx) => NutritionLocalStore.put(
        tx,
        _record,
        record.id,
        jsonDecode(jsonEncode(record.toJson())) as Json,
        state: 'local',
      ),
    );
    await load();
  }

  Future<void> delete(WorkoutRecord record) async {
    await store.transaction(
      (tx) => tx.delete(
        'resources',
        where: 'entity=? AND id=?',
        whereArgs: [_record, record.id],
      ),
    );
    await load();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// The signed-in account's workouts, for the library, Evolução and history.
class WorkoutScope extends InheritedNotifier<WorkoutLog> {
  const WorkoutScope({super.key, required WorkoutLog log, required super.child})
    : super(notifier: log);
  static WorkoutLog? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WorkoutScope>()?.notifier;
}
