import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/activity/presentation/evolution_source.dart';
import 'package:trainforge/features/food_reference/data/local_food_repository.dart';
import 'package:trainforge/features/history/domain/month_history.dart';
import 'package:trainforge/features/history/presentation/history_page.dart';
import 'package:trainforge/features/nutrition/data/nutrition_local_store.dart';
import 'package:trainforge/features/nutrition/data/offline_nutrition_repository.dart';
import 'package:trainforge/features/training_library/data/training_library.dart';
import 'package:trainforge/features/training_library/data/workout_log.dart';
import 'package:trainforge/features/training_library/presentation/training_session_page.dart';
import 'package:trainforge/l10n/generated/app_localizations.dart';

const _account = '77777777-7777-4777-8777-777777777777';

const _session = TrainingSession(
  id: 's-1',
  name: 'Treino em casa',
  cells: ['casa-iniciante'],
  minutes: 20,
  equipment: 'uma cadeira',
  benefit: null,
  dose: null,
  schedule: null,
  sourceAdvice: null,
  audience: null,
  requiresEquipment: null,
  noLoad: true,
  exercises: [
    TrainingExercise('Sentar e levantar', '2 séries de 8', 'Fonte A', null),
    TrainingExercise('Flexão na parede', '2 séries de 10', null, null),
  ],
  source: TrainingSource('Fonte A', null, null, null, null),
);

/// The database answers outside the test's clock.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  sqfliteFfiInit();
  late Database db;
  late NutritionLocalStore store;
  final now = DateTime(2026, 12, 30, 18);

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: false,
        onCreate: (db, _) => NutritionLocalStore.createSchema(db),
      ),
    );
    store = NutritionLocalStore(
      accountId: _account,
      currentAccountId: () => _account,
      databaseOpener: () async => db,
    );
  });
  tearDown(() => db.close());

  WorkoutRecord record(
    String id,
    DateTime at, {
    int? minutes = 20,
    Set<int> done = const {0},
  }) => WorkoutRecord(
    id: id,
    sessionId: _session.id,
    name: _session.name,
    at: at,
    minutes: minutes,
    done: done,
    exercises: 2,
  );

  test('finishing twice keeps one workout and ends the marks', () async {
    final log = WorkoutLog(store, now: () => now);
    addTearDown(log.dispose);
    final draft = await log.draft(_session);
    final marked = WorkoutDraft(draft.id, {1});
    await log.mark(_session, marked);
    // The app closed: the marks and the attempt come back.
    final back = await WorkoutLog(store, now: () => now).draft(_session);
    expect(back.id, draft.id);
    expect(back.done, {1});

    final done = record(draft.id, now, done: {1});
    await Future.wait([log.finish(done), log.finish(done)]);
    expect(log.records.single.done, {1});
    final next = await log.draft(_session);
    expect(next.done, isEmpty);
    expect(next.id, isNot(draft.id), reason: 'another workout the same day');

    // Yesterday's marks are not today's.
    await log.mark(_session, WorkoutDraft(next.id, {0}));
    final tomorrow = WorkoutLog(
      store,
      now: () => now.add(const Duration(days: 1)),
    );
    expect((await tomorrow.draft(_session)).done, isEmpty);

    await log.delete(log.records.single);
    expect(log.records, isEmpty);
    await log.restore(done);
    expect(log.records.single.id, draft.id);
  });

  test('workouts never enter the sync queue nor the food diary', () async {
    final log = WorkoutLog(store, now: () => now);
    final diary = OfflineNutritionRepository(
      store: store,
      autoSync: false,
      catalog: LocalFoodRepository(() async => throw StateError('unused')),
      syncAllowed: () => false,
    );
    addTearDown(() {
      log.dispose();
      diary.dispose();
    });
    await log.mark(_session, const WorkoutDraft('d', {0}));
    await log.finish(record('w', now));
    await diary.synchronize();
    expect(await db.query('outbox'), isEmpty);
    expect((diary.pendingCount, diary.conflictCount), (0, 0));
    expect(await diary.hasRecords(), isFalse);
    expect((await diary.entries('2026-12-30', '-03:00')).items, isEmpty);
    expect(
      await diary.mealsSince(now.subtract(const Duration(days: 9))),
      isEmpty,
    );
    final rows = await db.query('resources');
    expect(rows.single['sync_state'], 'local');
  });

  test('Evolução and history count the same days and minutes', () {
    final records = [
      record('a', DateTime(2026, 12, 30, 8)),
      record('b', DateTime(2026, 12, 30, 17), minutes: null),
      record('c', DateTime(2026, 12, 2, 9), minutes: 15),
      record('d', DateTime(2026, 11, 30, 9)),
    ];
    final data = buildEvolution(sessions: [], now: now, workouts: records);
    final month = workoutMonth([], Month.of(now), records);
    expect((data.minutes, data.streakDays), (35, 1));
    expect(month.minutes, 35);
    expect(month.days, {30, 2});
    expect(recentWorkouts([], records).map((w) => w.record!.id), [
      'b',
      'a',
      'c',
    ]);
  });

  Future<WorkoutLog> open(WidgetTester t, Widget page) async {
    t.view.physicalSize = const Size(420, 1700);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final log = WorkoutLog(store, now: () => now);
    addTearDown(log.dispose);
    await t.pumpWidget(
      WorkoutScope(
        log: log,
        child: MaterialApp(
          locale: const Locale('pt', 'BR'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: TrainForgeTheme.light,
          home: page,
        ),
      ),
    );
    await _settle(t);
    return log;
  }

  testWidgets('mark, "Fiz este treino", how it went: it is recorded', (
    t,
  ) async {
    final log = await open(
      t,
      TrainingSessionPage(session: _session, now: () => now),
    );
    expect(find.text('Fiz este treino'), findsOneWidget);
    final handle = t.ensureSemantics();
    await t.tap(find.bySemanticsLabel('Marcar como feito: Flexão na parede'));
    handle.dispose();
    await _settle(t);
    await t.tap(find.text('Fiz: 1 de 2'));
    await _settle(t);
    expect(find.text('20 min'), findsWidgets);
    await t.tap(find.byTooltip('5 minutos a mais'));
    await t.pump();
    await t.tap(find.text('Bom'));
    await t.pump();
    await t.tap(find.text('Guardar'));
    await _settle(t);
    final saved = log.records.single;
    expect(saved.done, {1});
    expect(
      (saved.minutes, saved.effort, saved.at),
      (25, WorkoutEffort.good, now),
    );
    // Ready for another one; the saved one can be undone.
    expect(find.text('Fiz este treino'), findsOneWidget);
    await t.tap(find.text('Desfazer'));
    await _settle(t);
    expect(log.records, isEmpty);
  });

  testWidgets('history lists the month and brings back a deleted workout', (
    t,
  ) async {
    await t.runAsync(() async {
      final log = WorkoutLog(store, now: () => now);
      await log.finish(record('w', now));
      log.dispose();
    });
    final log = await open(
      t,
      HistoryPage(initial: HistoryTab.workouts, now: () => now),
    );
    await t.runAsync(log.load);
    await _settle(t);
    expect(find.text('Treino em casa'), findsOneWidget);
    await t.tap(find.byTooltip('Apagar').last);
    await _settle(t);
    expect(find.text('Treino em casa'), findsNothing);
    await t.tap(find.text('Desfazer'));
    await _settle(t);
    expect(find.text('Treino em casa'), findsOneWidget);
    expect(log.records.single.id, 'w');
  });
}
