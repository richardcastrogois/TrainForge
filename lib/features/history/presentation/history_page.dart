import 'package:trainforge/core/l10n/localized_context.dart';
import 'package:trainforge/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/activity/domain/activity_repository.dart';
import 'package:trainforge/features/body/presentation/body_views.dart';
import 'package:trainforge/features/body/presentation/measures_views.dart';
import 'package:trainforge/features/history/data/food_month.dart';
import 'package:trainforge/features/history/domain/month_history.dart';
import 'package:trainforge/features/history/presentation/month_widgets.dart';
import 'package:trainforge/features/nutrition/domain/food_goals.dart';
import 'package:trainforge/features/nutrition/domain/nutrition.dart';
import 'package:trainforge/features/nutrition/presentation/hydration_card.dart'
    show waterFoodId;
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';
import 'package:trainforge/shared/widgets/info_note.dart';
import 'package:trainforge/shared/widgets/scoped_route.dart';
import 'package:trainforge/features/activity/presentation/evolution_source.dart';
import 'package:trainforge/features/training_library/data/workout_log.dart';

/// Opens the history with the same answers in scope (routes sit above the
/// signed-in tree).
Future<void> openHistory(
  BuildContext context, {
  required HistoryTab tab,
  NutritionRepository? nutrition,
  List<ActivityDetail> sessions = const [],
  void Function(DateTime day)? openDay,
}) => pushWithProfile<void>(
  context,
  HistoryPage(
    initial: tab,
    nutrition: nutrition,
    sessions: sessions,
    openDay: openDay,
  ),
);

/// "Histórico": one tab per kind of record, a month at a time, each month
/// against the one before. Only what was recorded; nothing is estimated.
class HistoryPage extends StatefulWidget {
  final HistoryTab initial;
  final NutritionRepository? nutrition;
  final List<ActivityDetail> sessions;
  final DateTime Function() now;
  final void Function(DateTime day)? openDay;
  const HistoryPage({
    super.key,
    required this.initial,
    this.nutrition,
    this.sessions = const [],
    this.now = DateTime.now,
    this.openDay,
  });
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  late HistoryTab tab = widget.initial;
  late final Month current = Month.of(widget.now());
  late Month month = current;
  FoodMonth? food, before;
  bool loading = false;
  int? day;
  List<Json>? dayItems;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    day = widget.now().day;
    load();
  }

  Future<void> load() async {
    final repository = widget.nutrition;
    if (repository == null) return;
    final g = ++_generation;
    setState(() => loading = true);
    final now = widget.now();
    final results = await Future.wait([
      loadFoodMonth(repository, month, now),
      loadFoodMonth(repository, month.previous, now),
    ]);
    if (!mounted || g != _generation) return;
    setState(() {
      food = results[0];
      before = results[1];
      loading = false;
    });
    await loadDay();
  }

  Future<void> loadDay() async {
    final repository = widget.nutrition;
    final selected = day;
    if (repository == null || selected == null) return;
    final g = _generation;
    try {
      final items = await dayEntries(
        repository,
        DateTime(month.year, month.month, selected),
      );
      if (mounted && g == _generation) setState(() => dayItems = items);
    } catch (_) {
      if (mounted && g == _generation) setState(() => dayItems = const []);
    }
  }

  void changeMonth(Month value) {
    setState(() {
      month = value;
      food = before = null;
      dayItems = null;
      // Today in the current month; otherwise the last day of the month.
      day = value == current ? widget.now().day : value.days;
    });
    load();
  }

  void selectDay(int value) {
    if (value > month.daysUntil(widget.now())) return;
    setState(() {
      day = value;
      dayItems = null;
    });
    loadDay();
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final tabs = [
      if (bodyAllowed(context)) ...[HistoryTab.weight, HistoryTab.measures],
      if (widget.nutrition != null) ...[HistoryTab.water, HistoryTab.energy],
      HistoryTab.workouts,
    ];
    final shown = tabs.contains(tab) ? tab : tabs.first;
    return FigmaRouteFrame(
      floating: true,
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          FigmaRouteFrame.floatingTop,
          20,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Text(
            l('historyTitle'),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                for (final t in tabs)
                  ChoiceChip(
                    label: Text(l('historyTab_${t.name}')),
                    selected: t == shown,
                    showCheckmark: false,
                    selectedColor: context.tf.primary,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: t == shown ? context.tf.onPrimary : null,
                    ),
                    onSelected: (_) => setState(() => tab = t),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Measures are few and far apart: all of them, not a month.
          if (shown != HistoryTab.measures) ...[
            MonthNav(month: month, current: current, onChange: changeMonth),
            const SizedBox(height: 12),
          ],
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: KeyedSubtree(
              key: ValueKey('${shown.name}-${month.year}-${month.month}'),
              child: switch (shown) {
                HistoryTab.weight => WeightMonthView(
                  month: month,
                  now: widget.now(),
                ),
                HistoryTab.measures => const MeasuresHistoryView(),
                HistoryTab.water => SkeletonFadeIn(
                  key: ValueKey(food != null),
                  child: _water(context),
                ),
                HistoryTab.energy => SkeletonFadeIn(
                  key: ValueKey(food != null),
                  child: _energy(context),
                ),
                HistoryTab.workouts => _workouts(context),
              },
            ),
          ),
          const SizedBox(height: 12),
          InfoNote(kind: NoteKind.source, body: l('historyRule')),
        ],
      ),
    );
  }

  String get _beforeName => DateFormat.MMMM(
    Localizations.localeOf(context).toLanguageTag(),
  ).format(month.previous.first);

  String _num(num v) => NumberFormat.decimalPattern(
    Localizations.localeOf(context).toLanguageTag(),
  ).format(v.round());

  /// "+210 ml vs outubro", or "sem registro em outubro".
  String? _delta(num? now, num? then, String unit) {
    if (now == null) return null;
    if (then == null) {
      return shellLabel(
        context,
        'historyNoBefore',
      ).replaceAll('{m}', _beforeName);
    }
    final d = (now - then).round();
    final sign = d > 0
        ? '+'
        : d < 0
        ? '−'
        : '';
    return shellLabel(context, 'historyVs')
        .replaceAll(
          '{d}',
          '$sign${_num(d.abs())}${unit.isEmpty ? '' : ' $unit'}',
        )
        .replaceAll('{m}', _beforeName);
  }

  Widget _loading() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: SkeletonPage(
      label: context.l10n.loadingDayRecords,
      cards: 2,
      title: false,
    ),
  );

  Widget _water(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final data = food;
    if (data == null) return _loading();
    final goal = FoodGoal.waterMl(
      OnboardingScope.maybeOf(context)?.profile?.bodyReference,
    );
    final stats = monthStats(
      month: month,
      weighIns: const [],
      food: data,
      waterGoalMl: goal,
    );
    final prev = before == null
        ? null
        : monthStats(
            month: month.previous,
            weighIns: const [],
            food: before,
            waterGoalMl: goal,
          );
    final values = {
      for (final e in data.entries)
        if (e.value.waterMl > 0) e.key: e.value.waterMl,
    };
    final water = [
      for (final e in dayItems ?? const <Json>[])
        if (e['foodId'] == waterFoodId) e,
    ]..sort((a, b) => '${b['occurredAt']}'.compareTo('${a['occurredAt']}'));
    final total = water.fold<double>(
      0,
      (s, e) => s + (double.tryParse('${e['quantity']}') ?? 0),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        CompareRow(
          children: [
            CompareTile(
              label: l('historyWaterAverage'),
              value: stats.waterMl == null ? '—' : _num(stats.waterMl!),
              unit: 'ml',
              note: _delta(
                stats.waterMl,
                prev?.waterDays == 0 ? null : prev?.waterMl,
                'ml',
              ),
            ),
            CompareTile(
              label: l('historyGoalDays'),
              value: '${stats.waterGoalDays}',
              unit: l('historyOf').replaceAll('{n}', '${stats.waterDays}'),
              note: _delta(
                stats.waterGoalDays,
                prev == null || prev.waterDays == 0 ? null : prev.waterGoalDays,
                '',
              ),
            ),
          ],
        ),
        MonthPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (values.isEmpty)
                Text(
                  l('historyEmpty'),
                  style: TextStyle(color: context.tf.muted),
                )
              else
                MonthBarChart(
                  values: values,
                  days: month.days,
                  goal: goal,
                  color: const Color(0xff9cc3ea),
                  hit: const Color(0xff2f7fcf),
                  selected: day,
                  onDay: selectDay,
                ),
              const SizedBox(height: 6),
              Text(
                l('historyWaterLegend'),
                style: TextStyle(fontSize: 11.5, color: context.tf.muted),
              ),
            ],
          ),
        ),
        if (day != null)
          MonthPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _dayArrows('${_num(total)} ml'),
                if (dayItems == null)
                  SkeletonList(label: context.l10n.loadingRecords, rows: 2)
                else if (water.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      l('historyDayEmpty'),
                      style: TextStyle(color: context.tf.muted),
                    ),
                  )
                else
                  for (final e in water)
                    _WaterRow(
                      entry: e,
                      onEdit: () => _editWater(e),
                      onDelete: () => _deleteWater(e),
                    ),
              ],
            ),
          ),
      ],
    );
  }

  /// "‹ Sat, 12 · 1.400 ml ›": a day at a time, for who cannot hit a bar
  /// 9 px wide. Stops at the month's ends and never goes past today.
  Widget _dayArrows(String value) {
    final n = day!;
    Widget arrow(IconData icon, String tip, int to) => IconButton.filledTonal(
      tooltip: shellLabel(context, tip),
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      onPressed: to < 1 || to > month.daysUntil(widget.now())
          ? null
          : () => selectDay(to),
      icon: Icon(icon),
    );
    return Row(
      children: [
        arrow(Icons.chevron_left, 'chartPrevious', n - 1),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Column(
              children: [
                Text(
                  _dayName(n),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  value,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.tf.muted),
                ),
              ],
            ),
          ),
        ),
        arrow(Icons.chevron_right, 'chartNext', n + 1),
      ],
    );
  }

  String _dayName(int n) {
    final d = DateTime(month.year, month.month, n);
    final text = DateFormat.MMMEd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(d);
    return text[0].toUpperCase() + text.substring(1);
  }

  Json _waterBody(Json e, int ml) => {
    'foodId': e['foodId'],
    'foodVersion': e['foodVersion'],
    'quantity': '$ml',
    'unit': 'g',
    'preparation': '',
    'occurredAt': e['occurredAt'],
    'timezone': e['timezone'] ?? offsetZone(widget.now()),
    'quantityEvidence': 'estimated',
    'revision': 0,
  };

  Future<void> _editWater(Json e) async {
    final repository = widget.nutrition;
    if (repository == null) return;
    final start = (double.tryParse('${e['quantity']}') ?? 200).round();
    final bottle = OnboardingScope.maybeOf(context)?.profile?.bottleMl ?? 500;
    final ml = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _WaterSheet(start: start, bottle: bottle),
    );
    if (ml == null || ml == start || !mounted) return;
    try {
      await repository.saveEntry(
        {
          ..._waterBody(e, ml),
          'revision': (e['calculation'] as Map?)?['revision'],
        },
        mutationKey(),
        id: e['id'] as String,
      );
    } catch (_) {
      if (mounted) _notice(shellLabel(context, 'historySaveFailed'));
    }
    await load();
  }

  Future<void> _deleteWater(Json e) async {
    final repository = widget.nutrition;
    if (repository == null) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final ml = (double.tryParse('${e['quantity']}') ?? 0).round();
    try {
      await repository.deleteEntry(
        e['id'] as String,
        (e['calculation'] as Map?)?['revision'] as int,
        mutationKey(),
      );
    } catch (_) {
      if (mounted) _notice(shellLabel(context, 'historySaveFailed'));
      return;
    }
    await load();
    if (!mounted) return;
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          shellLabel(context, 'historyWaterDeleted').replaceAll('{ml}', '$ml'),
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
        // Disappears by itself even with the action, but waits for whoever
        // uses a screen reader.
        persist: MediaQuery.accessibleNavigationOf(context),
        action: SnackBarAction(
          label: shellLabel(context, 'historyUndo'),
          onPressed: () async {
            await repository.saveEntry(_waterBody(e, ml), mutationKey());
            await load();
          },
        ),
      ),
    );
  }

  void _notice(String text) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Widget _energy(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final data = food;
    if (data == null) return _loading();
    final stats = monthStats(month: month, weighIns: const [], food: data);
    final prev = before == null
        ? null
        : monthStats(month: month.previous, weighIns: const [], food: before);
    final values = {
      for (final e in data.entries)
        if (e.value.kcal != null) e.key: e.value.kcal!,
    };
    final selected = day == null ? null : data[day!];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        CompareRow(
          children: [
            CompareTile(
              label: l('historyKcalAverage'),
              value: stats.kcal == null ? '—' : _num(stats.kcal!),
              unit: 'kcal',
              note: _delta(stats.kcal, prev?.kcal, 'kcal'),
            ),
            CompareTile(
              label: l('historyFoodDays'),
              value: '${stats.foodDays}',
              unit: l(
                'historyOf',
              ).replaceAll('{n}', '${month.daysUntil(widget.now())}'),
              note: _delta(
                stats.foodDays,
                prev == null || before!.isEmpty ? null : prev.foodDays,
                '',
              ),
            ),
          ],
        ),
        MonthPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (values.isEmpty)
                Text(
                  l('historyEmpty'),
                  style: TextStyle(color: context.tf.muted),
                )
              else
                MonthBarChart(
                  values: values,
                  days: month.days,
                  color: context.tf.primary,
                  hit: context.tf.primary,
                  selected: day,
                  onDay: selectDay,
                ),
              const SizedBox(height: 6),
              InfoNote(kind: NoteKind.tip, body: l('historyKcalNote')),
            ],
          ),
        ),
        if (day != null)
          MonthPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _dayArrows(
                  selected == null || !selected.ate
                      ? l('historyDayEmpty')
                      : selected.kcal == null
                      ? l('historyKcalUnknown')
                      : '${_num(selected.kcal!)} kcal',
                ),
                if (widget.openDay != null)
                  TextButton(
                    onPressed: () => widget.openDay!(
                      DateTime(month.year, month.month, day!),
                    ),
                    child: Text(l('historyOpenDay')),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _workouts(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final log = WorkoutScope.maybeOf(context);
    final records = log?.records ?? const <WorkoutRecord>[];
    final now = workoutMonth(widget.sessions, month, records);
    final then = workoutMonth(widget.sessions, month.previous, records);
    final anyBefore =
        widget.sessions.any(
          (s) => month.previous.contains(s.snapshot.startedAt.toLocal()),
        ) ||
        records.any((r) => month.previous.contains(r.at));
    final done = [
      for (final w in doneWorkouts(widget.sessions, records))
        if (month.contains(w.at)) w,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        CompareRow(
          children: [
            CompareTile(
              label: l('historyWorkoutDays'),
              value: '${now.days.length}',
              note: _delta(
                now.days.length,
                anyBefore ? then.days.length : null,
                '',
              ),
            ),
            CompareTile(
              label: l('historyMinutes'),
              value: _num(now.minutes),
              unit: 'min',
              note: _delta(now.minutes, anyBefore ? then.minutes : null, 'min'),
            ),
          ],
        ),
        MonthPanel(
          child: MonthCalendar(
            month: month,
            marked: now.days,
            today: month == current ? widget.now().day : null,
          ),
        ),
        for (final item in done)
          DoneWorkoutRow(
            item,
            onDelete: item.record == null || log == null
                ? null
                : () => _deleteWorkout(log, item.record!),
          ),
      ],
    );
  }

  Future<void> _deleteWorkout(WorkoutLog log, WorkoutRecord record) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await log.delete(record);
    } catch (_) {
      if (mounted) _notice(shellLabel(context, 'historySaveFailed'));
      return;
    }
    if (!mounted) return;
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(shellLabel(context, 'workoutDeleted')),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          persist: MediaQuery.accessibleNavigationOf(context),
          action: SnackBarAction(
            label: shellLabel(context, 'historyUndo'),
            onPressed: () => log.restore(record).ignore(),
          ),
        ),
      );
  }
}

class _WaterRow extends StatelessWidget {
  final Json entry;
  final VoidCallback onEdit, onDelete;
  const _WaterRow({
    required this.entry,
    required this.onEdit,
    required this.onDelete,
  });
  @override
  Widget build(BuildContext context) {
    final ml = (double.tryParse('${entry['quantity']}') ?? 0).round();
    final at = DateTime.tryParse('${entry['occurredAt']}')?.toLocal();
    final time = at == null
        ? ''
        : MaterialLocalizations.of(
            context,
          ).formatTimeOfDay(TimeOfDay.fromDateTime(at));
    return Dismissible(
      key: ValueKey(entry['id']),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: const Color(0xfff6d9d0),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline, color: Color(0xff9a3b1d)),
      ),
      onDismissed: (_) => onDelete(),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: context.tf.blue,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.water_drop,
                size: 18,
                color: Color(0xff2f7fcf),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$ml ml',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    time,
                    style: TextStyle(fontSize: 12, color: context.tf.muted),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: shellLabel(context, 'historyEdit'),
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: shellLabel(context, 'historyDelete'),
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }
}

/// Changes the amount of one water record: ±50 ml or a common size.
class _WaterSheet extends StatefulWidget {
  final int start, bottle;
  const _WaterSheet({required this.start, required this.bottle});
  @override
  State<_WaterSheet> createState() => _WaterSheetState();
}

class _WaterSheetState extends State<_WaterSheet> {
  late int ml = widget.start;
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final sizes = {200, 300, widget.bottle}.toList()..sort();
    Widget step(IconData icon, int by, String tip) => IconButton.filledTonal(
      tooltip: tip,
      iconSize: 26,
      onPressed: () => setState(() => ml = (ml + by).clamp(50, 3000)),
      icon: Icon(icon),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            l('historyWaterEdit'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          Row(
            children: [
              step(Icons.remove, -50, l('historyLess50')),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    '$ml ml',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              step(Icons.add, 50, l('historyMore50')),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              for (final s in sizes)
                ChoiceChip(
                  label: Text('$s ml'),
                  selected: ml == s,
                  onSelected: (_) => setState(() => ml = s),
                ),
            ],
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, ml),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
            child: Text(l('bottleSave')),
          ),
        ],
      ),
    );
  }
}
