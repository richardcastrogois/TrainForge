import 'package:flutter/material.dart';
import 'package:trainforge/core/l10n/localized_context.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/shared/widgets/info_note.dart';
import 'package:trainforge/shared/widgets/main_action.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/training_library.dart';
import '../data/workout_log.dart';
import 'training_library_page.dart';

/// One session: what to do, with a square to mark each exercise as done, and
/// "Fiz este treino". The marks of the day stay if the app closes. Tapping an
/// exercise opens what the source says about it (its video will go there).
class TrainingSessionPage extends StatefulWidget {
  final TrainingSession session;
  final DateTime Function() now;
  const TrainingSessionPage({
    super.key,
    required this.session,
    this.now = DateTime.now,
  });
  @override
  State<TrainingSessionPage> createState() => _TrainingSessionPageState();
}

class _TrainingSessionPageState extends State<TrainingSessionPage> {
  WorkoutDraft draft = WorkoutDraft.start();
  WorkoutLog? log;
  bool _read = false, _touched = false, saving = false;

  TrainingSession get session => widget.session;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    log = WorkoutScope.maybeOf(context);
    if (_read || log == null) return;
    _read = true;
    log!.draft(session).then((value) {
      // What the person touched before the answer wins.
      if (mounted && !_touched) setState(() => draft = value);
    });
  }

  Future<void> toggle(int index) async {
    _touched = true;
    final done = {...draft.done};
    done.contains(index) ? done.remove(index) : done.add(index);
    final marked = WorkoutDraft(draft.id, done);
    setState(() => draft = marked);
    try {
      await log?.mark(session, marked);
    } catch (_) {
      // The mark stays on screen and goes with "Fiz este treino"; only
      // closing the app now would lose it.
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(trainingLabel(context, 'saveFailed'))),
        );
    }
  }

  Future<void> finish() async {
    final log = this.log;
    if (log == null || saving) return;
    final messenger = ScaffoldMessenger.of(context);
    final result = await showModalBottomSheet<_HowItWent>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _HowSheet(minutes: session.minutes, now: widget.now),
    );
    if (result == null || !mounted) return;
    setState(() => saving = true);
    final record = WorkoutRecord(
      id: draft.id,
      sessionId: session.id,
      name: session.name,
      at: result.at,
      minutes: result.minutes,
      effort: result.effort,
      done: draft.done,
      exercises: session.exercises.length,
    );
    var saved = true;
    try {
      await log.finish(record);
    } catch (_) {
      saved = false;
    }
    if (!mounted) return;
    setState(() {
      saving = false;
      // The next one is another workout, even of the same session today.
      if (saved) draft = WorkoutDraft.start();
    });
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(trainingLabel(context, saved ? 'saved' : 'saveFailed')),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          persist: MediaQuery.accessibleNavigationOf(context),
          action: saved
              ? SnackBarAction(
                  label: trainingLabel(context, 'undo'),
                  onPressed: () => log.delete(record).ignore(),
                )
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => trainingLabel(context, k);
    final s = session;
    final theme = Theme.of(context).textTheme;
    Widget section(String key, String? text) => text == null || text.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l(key), style: theme.titleSmall),
                const SizedBox(height: 4),
                Text(text),
              ],
            ),
          );
    final done = draft.done.length, total = s.exercises.length;
    return Scaffold(
      appBar: AppBar(title: Text(s.name)),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (s.minutes != null)
                      Chip(
                        avatar: const Icon(Icons.timer_outlined, size: 18),
                        label: Text('${s.minutes} ${l('minutes')}'),
                      ),
                    if (s.noLoad) Chip(label: Text(l('noLoad'))),
                  ],
                ),
                const SizedBox(height: 8),
                InfoNote(kind: NoteKind.warning, body: l('safety')),
                section('equipment', s.requiresEquipment ?? s.equipment),
                Padding(
                  padding: const EdgeInsets.only(top: 14, bottom: 8),
                  child: Text(l('exercises'), style: theme.titleSmall),
                ),
                for (final (i, e) in s.exercises.indexed) ...[
                  _ExerciseRow(
                    exercise: e,
                    done: draft.done.contains(i),
                    onToggle: log == null || saving ? null : () => toggle(i),
                  ),
                  const SizedBox(height: 8),
                ],
                section('dose', s.dose),
                section('advice', s.sourceAdvice),
                const SizedBox(height: 8),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 12),
                  expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                  title: Text(l('about'), style: theme.titleSmall),
                  children: [
                    Text(
                      [
                        s.source.name,
                        ?s.source.responsible,
                        ?s.source.locator,
                        ?s.source.license,
                      ].join('\n'),
                    ),
                    section('audience', s.audience),
                    section('benefit', s.benefit),
                    if (s.source.url != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => launchUrl(
                            Uri.parse(s.source.url!),
                            mode: LaunchMode.externalApplication,
                          ),
                          icon: const Icon(Icons.open_in_new),
                          label: Text(l('openSource')),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(l('content'), style: theme.bodySmall),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              12 + MediaQuery.paddingOf(context).bottom,
            ),
            child: log == null
                ? Text(l('signIn'), textAlign: TextAlign.center)
                : MainAction(
                    label: done == 0
                        ? l('did')
                        : l('didSome')
                              .replaceAll('{n}', '$done')
                              .replaceAll('{t}', '$total'),
                    icon: Icons.check,
                    onPressed: saving ? null : finish,
                  ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseRow extends StatefulWidget {
  final TrainingExercise exercise;
  final bool done;
  final VoidCallback? onToggle;
  const _ExerciseRow({
    required this.exercise,
    required this.done,
    required this.onToggle,
  });
  @override
  State<_ExerciseRow> createState() => _ExerciseRowState();
}

class _ExerciseRowState extends State<_ExerciseRow> {
  bool open = false;

  @override
  Widget build(BuildContext context) {
    final e = widget.exercise, done = widget.done;
    final more = [?e.benefit, ?e.source].join('\n');
    return Material(
      color: done ? context.tf.soft : context.tf.surface,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Semantics(
              expanded: more.isEmpty ? null : open,
              child: InkWell(
                onTap: more.isEmpty ? null : () => setState(() => open = !open),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        e.name,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: done ? context.tf.muted : context.tf.ink,
                        ),
                      ),
                      if (e.dose != null) Text(e.dose!),
                      if (open)
                        Text(more, style: TextStyle(color: context.tf.muted)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (widget.onToggle != null)
            Semantics(
              container: true,
              checked: done,
              label: trainingLabel(context, 'mark').replaceAll('{e}', e.name),
              excludeSemantics: true,
              onTap: widget.onToggle,
              child: InkResponse(
                onTap: widget.onToggle,
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: done ? context.tf.primary : null,
                      border: Border.all(color: context.tf.primary, width: 2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: done
                        ? Icon(Icons.check, color: context.tf.onPrimary)
                        : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

typedef _HowItWent = ({DateTime at, int? minutes, WorkoutEffort? effort});

/// "Como foi o treino?": when, how long and how it felt. The time starts at
/// what the source says the session takes; effort starts empty.
class _HowSheet extends StatefulWidget {
  final int? minutes;
  final DateTime Function() now;
  const _HowSheet({required this.minutes, required this.now});
  @override
  State<_HowSheet> createState() => _HowSheetState();
}

class _HowSheetState extends State<_HowSheet> {
  late int? minutes = widget.minutes;

  /// Null is "now".
  DateTime? at;
  WorkoutEffort? effort;

  Future<void> pick({required bool otherDay}) async {
    final now = widget.now();
    var day = DateUtils.dateOnly(now);
    if (otherDay) {
      final chosen = await showDatePicker(
        context: context,
        initialDate: day.subtract(const Duration(days: 1)),
        firstDate: day.subtract(const Duration(days: 365)),
        lastDate: day,
      );
      if (chosen == null || !mounted) return;
      day = chosen;
    }
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now),
    );
    if (time == null || !mounted) return;
    final value = DateTime(
      day.year,
      day.month,
      day.day,
      time.hour,
      time.minute,
    );
    // A workout done is never in the future.
    setState(() => at = value.isAfter(now) ? null : value);
  }

  void step(int by) {
    final next = (minutes ?? 0) + by;
    if (next < 0 || next > 600) return;
    setState(() => minutes = next == 0 ? null : next);
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => trainingLabel(context, k);
    final chosen = at;
    final today = chosen != null && DateUtils.isSameDay(chosen, widget.now());
    final title = Theme.of(context).textTheme.titleSmall;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(
            l('how'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          Text(l('when'), style: title),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: Text(l('now')),
                selected: chosen == null,
                onSelected: (_) => setState(() => at = null),
              ),
              ChoiceChip(
                label: Text(l('earlier')),
                selected: today,
                onSelected: (_) => pick(otherDay: false),
              ),
              ChoiceChip(
                label: Text(l('otherDay')),
                selected: chosen != null && !today,
                onSelected: (_) => pick(otherDay: true),
              ),
            ],
          ),
          if (chosen != null)
            Text(
              context.displayTimestamp(chosen.toIso8601String()),
              style: TextStyle(color: context.tf.muted),
            ),
          Text(l('howLong'), style: title),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 14,
            children: [
              IconButton.filledTonal(
                tooltip: l('less'),
                onPressed: () => step(-5),
                icon: const Icon(Icons.remove),
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  minutes == null ? l('noMinutes') : '$minutes ${l('minutes')}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: l('more'),
                onPressed: () => step(5),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          Text(l('effort'), style: title),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final e in WorkoutEffort.values)
                ChoiceChip(
                  label: Text(l(e.name)),
                  selected: effort == e,
                  onSelected: (on) => setState(() => effort = on ? e : null),
                ),
            ],
          ),
          InfoNote(kind: NoteKind.tip, body: l('onlyPhone')),
          MainAction(
            label: l('save'),
            icon: Icons.check,
            onPressed: () => Navigator.pop(context, (
              at: at ?? widget.now(),
              minutes: minutes,
              effort: effort,
            )),
          ),
        ],
      ),
    );
  }
}
