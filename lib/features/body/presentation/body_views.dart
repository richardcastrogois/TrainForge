import 'dart:math' as math;

import 'package:trainforge/features/onboarding/body_reference_sheet.dart';
import 'package:trainforge/features/onboarding/about_you_page.dart';
import 'package:trainforge/shared/widgets/quick_settings.dart';
import 'package:trainforge/shared/widgets/ui_scale.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'
    show DateFormat, NumberFormat, toBeginningOfSentenceCase;
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/body/domain/body.dart';
import 'package:trainforge/features/body/domain/measures.dart';
import 'package:trainforge/features/body/presentation/measures_views.dart';
import 'package:trainforge/features/body/presentation/weigh_icon.dart';
import 'package:trainforge/features/history/domain/month_history.dart';
import 'package:trainforge/features/history/presentation/history_page.dart';
import 'package:trainforge/features/history/presentation/month_widgets.dart';
import 'package:trainforge/features/legal/legal_controller.dart';
import 'package:trainforge/features/nutrition/domain/energy.dart' show isAdult;
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';
import 'package:trainforge/shared/widgets/info_note.dart';
import 'package:trainforge/shared/widgets/main_action.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';

/// Body data needs the health-data consent, like height and weight in the
/// first questions.
bool bodyAllowed(BuildContext context) {
  final scope = OnboardingScope.maybeOf(context);
  if (scope == null) return false;
  return LegalScope.maybeOf(context)?.healthGranted(scope.accountId) == true;
}

String _kg(BuildContext context, double kg) => NumberFormat(
  '0.0',
  Localizations.localeOf(context).toLanguageTag(),
).format(kg);

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _signed(BuildContext context, double kg) {
  final r = (kg * 10).round() / 10;
  final sign = r > 0
      ? '+'
      : r < 0
      ? '−'
      : '';
  return '$sign${_kg(context, r.abs())}';
}

/// "Quanto você pesa hoje?": starts at the last weight, ±0,1 kg buttons, a
/// ruler to drag and the day (today or another).
/// With [edit], changes that weigh-in (same day by default).
Future<void> showWeighIn(BuildContext context, {WeighIn? edit}) {
  final scope = OnboardingScope.maybeOf(context);
  if (scope == null) return Future.value();
  final profile = scope.profile;
  final start =
      edit?.kg ??
      (profile?.weighIns.isNotEmpty == true
          ? profile!.weighIns.last.kg
          : (profile?.weightKg ?? 70).toDouble());
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _WeighInSheet(
      start: start,
      day: edit?.day,
      save: (entry) async {
        // Moving a weigh-in to another day leaves no copy behind.
        if (edit != null && !_sameDay(edit.day, entry.day)) {
          await scope.deleteWeighIn(edit.day);
        }
        await scope.saveWeighIn(entry);
      },
    ),
  );
}

class _WeighInSheet extends StatefulWidget {
  final double start;
  final DateTime? day;
  final Future<void> Function(WeighIn entry) save;
  const _WeighInSheet({required this.start, this.day, required this.save});
  @override
  State<_WeighInSheet> createState() => _WeighInSheetState();
}

class _WeighInSheetState extends State<_WeighInSheet> {
  late double kg = widget.start;
  late DateTime? day =
      widget.day != null && !_sameDay(widget.day!, DateTime.now())
      ? widget.day
      : null;
  double drag = 0;

  /// The part of a 0,1 kg step the finger has moved (−10…10 px): the ruler
  /// follows it every frame, so it glides with the finger instead of
  /// jumping once per step. Only the ruler repaints.
  final residual = ValueNotifier<double>(0);

  @override
  void dispose() {
    residual.dispose();
    super.dispose();
  }

  void nudge(double by) {
    final next = double.parse(
      (kg + by).clamp(WeighIn.minKg, WeighIn.maxKg).toStringAsFixed(1),
    );
    if (next == kg) return;
    HapticFeedback.selectionClick();
    setState(() => kg = next);
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final today = DateTime.now();
    final picked = day;
    Widget step(IconData icon, double by, String label) => Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: () => nudge(by),
      child: Material(
        color: context.tf.soft,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => nudge(by),
          child: SizedBox.square(
            dimension: 52,
            child: Icon(icon, color: context.tf.primary, size: 26),
          ),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 +
            MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l('weighQuestion'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              step(Icons.remove, -.1, l('weighLess')),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: _kg(context, kg),
                            style: const TextStyle(
                              fontSize: 44,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          TextSpan(
                            text: ' kg',
                            style: TextStyle(
                              fontSize: 16,
                              color: context.tf.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              step(Icons.add, .1, l('weighMore')),
            ],
          ),
          const SizedBox(height: 12),
          // Drag sideways: every 10 px is 0,1 kg.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: (d) {
              drag -= d.delta.dx;
              while (drag.abs() >= 10) {
                nudge(drag > 0 ? .1 : -.1);
                drag -= drag > 0 ? 10 : -10;
              }
              residual.value = drag;
            },
            onHorizontalDragEnd: (_) {
              drag = 0;
              residual.value = 0;
            },
            child: RepaintBoundary(
              child: SizedBox(
                height: 40,
                child: CustomPaint(
                  painter: _Ruler(
                    position: kg * 100,
                    residual: residual,
                    tick: context.tf.primary,
                    fill: context.tf.soft,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(l('weighToday')),
                selected: picked == null,
                onSelected: (_) => setState(() => day = null),
              ),
              ChoiceChip(
                label: Text(
                  picked == null
                      ? l('weighOtherDay')
                      : MaterialLocalizations.of(
                          context,
                        ).formatShortDate(picked),
                ),
                selected: picked != null,
                onSelected: (_) async {
                  final chosen = await showDatePicker(
                    context: context,
                    initialDate: picked ?? today,
                    firstDate: DateTime(today.year - 5),
                    lastDate: today,
                  );
                  if (chosen != null && mounted) setState(() => day = chosen);
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l('weighTip'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: context.tf.muted),
          ),
          const SizedBox(height: 14),
          MainAction(
            label: l('bottleSave'),
            icon: Icons.check,
            height: 50,
            onPressed: () async {
              await widget.save(WeighIn(day ?? today, kg));
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}

/// Ticks every 10 px (0,1 kg), a long one every 0,5 kg, under a fixed
/// orange mark; [position] is the weight in 10-px steps and [residual]
/// the finger's movement inside the current step.
class _Ruler extends CustomPainter {
  final double position;
  final ValueListenable<double> residual;
  final Color tick, fill;
  _Ruler({
    required this.position,
    required this.residual,
    required this.tick,
    required this.fill,
  }) : super(repaint: residual);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      Paint()..color = fill,
    );
    final paint = Paint()
      ..color = tick.withValues(alpha: .4)
      ..strokeWidth = 1.5;
    final at = position + residual.value;
    final center = size.width / 2;
    final first = ((at - center) / 10).floor();
    final last = ((at + center) / 10).ceil();
    for (var i = first; i <= last; i++) {
      final x = center + i * 10 - at;
      final long = i % 5 == 0;
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x, size.height * (long ? .35 : .6)),
        paint,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center, size.height / 2),
          width: 3,
          height: size.height - 8,
        ),
        const Radius.circular(2),
      ),
      Paint()..color = TrainForgeTheme.highlight,
    );
  }

  @override
  bool shouldRepaint(_Ruler old) =>
      old.position != position || old.residual != residual;
}

/// Evolução's "Corpo": current weight, change in the week, the line of the
/// last weeks and the BMI band. Opens the body page; without a weigh-in it
/// invites the first one. Hidden without health-data consent.
class BodyCard extends StatelessWidget {
  const BodyCard({super.key});
  @override
  Widget build(BuildContext context) {
    if (!bodyAllowed(context)) return const SizedBox.shrink();
    String l(String k) => shellLabel(context, k);
    final scope = OnboardingScope.maybeOf(context)!;
    final profile = scope.profile;
    final all = profile?.weighIns ?? const <WeighIn>[];
    final weeks = weeklyAverages(all);
    final now = DateTime.now();
    final due = (profile?.weighReminder ?? true) && weighInDue(all, now);
    final last = all.isEmpty ? null : all.last;
    final index = _bmiWithWaist(last, profile);
    final change = weeks.length < 2
        ? null
        : weeks.last.kg - weeks[weeks.length - 2].kg;
    // Short phones: a tighter card so Evolução still fits one screen.
    final short = context.uiCompact;
    return _Panel(
      padding: context.ui(short ? 10 : 14),
      onTap: () => openBody(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              WeighIcon(color: context.tf.primary),
              const SizedBox(width: 8),
              Text(
                l('bodyTitle'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              if (due && last != null)
                _Chip(l('weighDue'), orange: true)
              else if (last != null)
                Flexible(
                  child: Text(
                    // Day and month only: the year never fits a small card.
                    DateFormat.MMMd(
                      Localizations.localeOf(context).toLanguageTag(),
                    ).format(last.day),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: context.tf.muted),
                  ),
                ),
            ],
          ),
          SizedBox(height: short ? 4 : 8),
          if (last == null) ...[
            Text(
              l('bodyEmpty'),
              style: TextStyle(fontSize: 12.5, color: context.tf.muted),
            ),
            const SizedBox(height: 10),
            MainAction(
              label: l('weighRecord'),
              icon: Icons.add,
              height: 46,
              onPressed: () => showWeighIn(context),
            ),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _KgCount(last.kg, size: short ? 24 : 30),
                      ),
                      if (change != null)
                        _Chip(
                          '${_signed(context, change)} kg ${l('bodyInWeek')}',
                          orange: change > 0,
                        ),
                      if (index == null)
                        Padding(
                          padding: EdgeInsets.only(top: short ? 4 : 6),
                          child: Text(
                            l(
                              profile?.heightCm == null
                                  ? 'bmiNeedHeightShort'
                                  : 'bmiNeedWaistShort',
                            ),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: context.tf.muted,
                            ),
                          ),
                        ),
                      if (index != null) ...[
                        SizedBox(height: short ? 4 : 8),
                        Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'IMC',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: context.tf.muted,
                              ),
                            ),
                            Text(
                              _kg(context, index),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (!underAdult(profile, now))
                              _Chip(
                                l(
                                  'bmi_${BmiBand.of(index, profile?.origin).name}',
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (weeks.length >= 2)
                  SizedBox(
                    width: 120,
                    height: 56,
                    child: _WeekLine(weeks: weeks, spark: true),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// The BMI shows only once the waist was measured: alone it does not tell
/// fat from muscle, and the Lancet commission (Rubino et al., 2025) reads
/// it as a screening to be confirmed with the waist or another measure.
double? _bmiWithWaist(WeighIn? last, OnboardingProfile? profile) {
  if (last == null || profile == null) return null;
  if (!latestMeasures(profile.measures).containsKey(MeasureSite.waist)) {
    return null;
  }
  return bmi(last.kg, profile.heightCm);
}

/// ⚙️ of Corpo and Medidas: body table, origin, basic or full measures and
/// both reminders, in one bottom sheet.
Future<void> showBodySettings(BuildContext context) {
  String l(String k) => shellLabel(context, k);
  return showQuickSettings(
    context,
    title: l('quickBodyTitle'),
    rows: (sheet) {
      final scope = OnboardingScope.maybeOf(sheet)!;
      final p = scope.profile;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          QuickSettingRow(
            emoji: '🧍',
            tint: context.tf.nutrition,
            title: l('aboutTable'),
            value: p?.bodyReference == null
                ? l('aboutNone')
                : l('aboutTable_${p!.bodyReference}'),
            onTap: () => showBodyReferenceSheet(sheet),
          ),
          QuickSettingRow(
            emoji: '🌍',
            tint: context.tf.blue,
            title: l('aboutOrigin'),
            value: p?.origin == null
                ? l('aboutNone')
                : (lowerBmiOrigins.contains(p!.origin)
                          ? l('originUsingNice')
                          : l('originUsingWho'))
                      .replaceAll('{o}', l('origin_${p.origin}')),
            onTap: () => showOriginPicker(sheet),
          ),
          QuickSettingRow(
            emoji: '📏',
            title: l('measuresTitle'),
            value: l(
              (p?.measureFull ?? false) ? 'measuresFull' : 'measuresBasic',
            ),
            trailing: Switch(
              value: p?.measureFull ?? false,
              onChanged: scope.saveMeasureFull,
            ),
          ),
          QuickSettingRow(
            emoji: '🔔',
            tint: context.tf.yellow,
            title: l('weighReminder'),
            value: l('weighReminderHint'),
            trailing: Switch(
              value: p?.weighReminder ?? true,
              onChanged: scope.saveWeighReminder,
            ),
          ),
          QuickSettingRow(
            emoji: '📐',
            tint: context.tf.yellow,
            title: l('measureReminder'),
            value: l('measureReminderHint'),
            trailing: Switch(
              value: p?.measureReminder ?? true,
              onChanged: scope.saveMeasureReminder,
            ),
          ),
        ],
      );
    },
  );
}

/// Opens the body page with the same answers in scope (routes sit above
/// the signed-in tree).
void openBody(BuildContext context) {
  final scope = OnboardingScope.maybeOf(context);
  final legal = LegalScope.maybeOf(context);
  if (scope == null) return;
  Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) {
        Widget page = OnboardingScope(
          controller: scope.notifier!,
          accountId: scope.accountId,
          child: const BodyPage(),
        );
        if (legal != null) {
          page = LegalScope(controller: legal, child: page);
        }
        return page;
      },
    ),
  );
}

/// "Corpo": a month at a time. The month's average against the month
/// before, every weigh-in of the month on a line that stops on days without
/// one, the BMI band, "Registrar peso", the weekly reminder and the list of
/// the month's weigh-ins (edit or delete).
class BodyPage extends StatefulWidget {
  final DateTime Function() now;
  const BodyPage({super.key, this.now = DateTime.now});
  @override
  State<BodyPage> createState() => _BodyPageState();
}

/// Adult bands (BMI) do not apply under 19.
bool underAdult(OnboardingProfile? p, DateTime now) =>
    p?.birthYear != null && !isAdult(p!.birthYear!, now);

class _BodyPageState extends State<BodyPage> {
  late final Month current = Month.of(widget.now());
  late Month month = current;

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final scope = OnboardingScope.maybeOf(context);
    final profile = scope?.profile;
    final all = profile?.weighIns ?? const <WeighIn>[];
    final last = all.isEmpty ? null : all.last;
    final index = _bmiWithWaist(last, profile);
    final muted = TextStyle(fontSize: 12, color: context.tf.muted);
    final monthBmi = _monthBmi(context, all, month, profile?.heightCm);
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
          PageTitle(
            title: l('bodyTitle'),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            onHistory: () => openHistory(context, tab: HistoryTab.weight),
            onSettings: () => showBodySettings(context),
          ),
          // The current month only: other months are in the history (the
          // calendar button beside the title).
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: WeightMonthView(
              key: ValueKey(month),
              month: month,
              now: widget.now(),
              tiles: false,
              list: false,
              onAdd: () => showWeighIn(context),
            ),
          ),
          if (index != null && underAdult(profile, widget.now())) ...[
            const SizedBox(height: 12),
            InfoNote(kind: NoteKind.warning, body: l('bmiUnder19')),
          ] else if (index != null) ...[
            const SizedBox(height: 12),
            _Panel(
              child: _BmiBlock(
                value: index,
                average: monthBmi.$1,
                averageNote: monthBmi.$2,
              ),
            ),
          ] else if (last != null) ...[
            const SizedBox(height: 12),
            _Panel(
              child: profile?.heightCm == null
                  ? Text(l('bmiNeedHeight'), style: muted)
                  : _BmiShortNote(text: l('bmiNeedWaist')),
            ),
          ],
          // The origin question until answered; then it lives in ⚙️.
          if (index != null && profile?.origin == null) ...[
            const SizedBox(height: 12),
            const _OriginCard(),
          ],
          const SizedBox(height: 12),
          const MeasuresCard(),
          const SizedBox(height: 12),
          InfoNote(kind: NoteKind.source, body: l('bodySourceNote')),
        ],
      ),
    );
  }
}

/// The weight of one month: its average and BMI against the month before,
/// the daily line and the month's weigh-ins with edit and delete. Used by
/// Corpo and by the history.
class WeightMonthView extends StatelessWidget {
  final Month month;
  final DateTime now;

  /// The average and BMI tiles on top (the history); Corpo shows the
  /// average inside the chart and the BMI average in its BMI card.
  final bool tiles;

  /// The month's weigh-ins under the chart (Corpo shows them lower down).
  final bool list;

  /// "Registrar peso" as a small "+" beside the month (Corpo).
  final VoidCallback? onAdd;
  const WeightMonthView({
    super.key,
    required this.month,
    required this.now,
    this.tiles = true,
    this.list = true,
    this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final scope = OnboardingScope.maybeOf(context);
    final profile = scope?.profile;
    final all = profile?.weighIns ?? const <WeighIn>[];
    final values = weightDays(all, month);
    final before = weightDays(all, month.previous);
    final avg = average(values.values), prev = average(before.values);
    final height = profile?.heightCm;
    final index = avg == null ? null : bmi(avg, height);
    final prevIndex = prev == null ? null : bmi(prev, height);
    final beforeName = DateFormat.MMMM(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(month.previous.first);
    String? note(double? a, double? b, String unit) => a == null
        ? null
        : b == null
        ? l('historyNoBefore').replaceAll('{m}', beforeName)
        : l('historyVs')
              .replaceAll('{d}', '${_signed(context, a - b)}$unit')
              .replaceAll('{m}', beforeName);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (tiles)
          CompareRow(
            children: [
              CompareTile(
                label: l('historyWeightAverage'),
                value: avg == null ? '—' : _kg(context, avg),
                unit: 'kg',
                note: note(avg, prev, ' kg'),
              ),
              CompareTile(
                label: l('historyBmiAverage'),
                value: index == null ? '—' : _kg(context, index),
                note: index == null ? null : note(index, prevIndex, ''),
              ),
            ],
          ),
        MonthPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // On Corpo (no tiles, no month picker) the card names its month.
              if (!tiles) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        toBeginningOfSentenceCase(
                          DateFormat.MMMM(
                            Localizations.localeOf(context).toLanguageTag(),
                          ).format(month.first),
                        ),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (onAdd != null)
                      CardAddButton(label: l('weighRecord'), onTap: onAdd!),
                  ],
                ),
                const SizedBox(height: 6),
              ],
              if (values.isEmpty)
                Text(
                  l('historyEmpty'),
                  style: TextStyle(color: context.tf.muted),
                )
              else
                MonthLineChart(
                  values: values,
                  days: month.days,
                  today: month.contains(now) ? now.day : null,
                  format: (v) => _kg(context, v),
                  height: tiles ? 170 : 112,
                  average: avg,
                  averageLabel: avg == null
                      ? null
                      : '${l('historyAverageShort')} ${_kg(context, avg)} kg',
                ),
              const SizedBox(height: 6),
              if (!tiles && note(avg, prev, ' kg') != null)
                Text(
                  note(avg, prev, ' kg')!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.tf.primary,
                  ),
                ),
              Text(
                '${l('historyWeightLegend')} ${l('historyAverageLegend')}',
                style: TextStyle(fontSize: 11.5, color: context.tf.muted),
              ),
            ],
          ),
        ),
        if (list) _MonthWeighIns(month: month),
      ],
    );
  }
}

/// The weigh-ins of one month, newest first, each with edit and delete.
/// Nothing when the month has none.
class _MonthWeighIns extends StatelessWidget {
  final Month month;
  const _MonthWeighIns({required this.month});
  @override
  Widget build(BuildContext context) {
    final scope = OnboardingScope.maybeOf(context);
    final all = scope?.profile?.weighIns ?? const <WeighIn>[];
    final list = [
      for (final w in all)
        if (month.contains(w.day)) w,
    ].reversed.toList();
    if (list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.zero,
      child: MonthPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final w in list) _WeighRow(entry: w, scope: scope)],
        ),
      ),
    );
  }
}

class _WeighRow extends StatelessWidget {
  final WeighIn entry;
  final OnboardingScope? scope;
  const _WeighRow({required this.entry, required this.scope});
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final w = entry, scope = this.scope;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.tf.soft,
              shape: BoxShape.circle,
            ),
            child: WeighIcon(size: 20, color: context.tf.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_kg(context, w.kg)} kg',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  MaterialLocalizations.of(context).formatMediumDate(w.day),
                  style: TextStyle(fontSize: 12, color: context.tf.muted),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: l('historyEdit'),
            onPressed: () => showWeighIn(context, edit: w),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: l('historyDelete'),
            onPressed: scope == null
                ? null
                : () async {
                    final messenger = ScaffoldMessenger.maybeOf(context);
                    final text = l('historyWeightDeleted');
                    final undo = l('historyUndo');
                    final still = MediaQuery.accessibleNavigationOf(context);
                    await scope.deleteWeighIn(w.day);
                    messenger?.hideCurrentSnackBar();
                    messenger?.showSnackBar(
                      SnackBar(
                        content: Text(text),
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 6),
                        // Disappears by itself even with the action, but
                        // waits for whoever uses a screen reader.
                        persist: still,
                        action: SnackBarAction(
                          label: undo,
                          onPressed: () => scope.saveWeighIn(w),
                        ),
                      ),
                    );
                  },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}

/// The BMI of the month's average weight and how it compares with the
/// month before (or that the month before has no weigh-in).
(double?, String?) _monthBmi(
  BuildContext context,
  List<WeighIn> all,
  Month month,
  int? heightCm,
) {
  String l(String k) => shellLabel(context, k);
  final avg = average(weightDays(all, month).values);
  final prev = average(weightDays(all, month.previous).values);
  final index = avg == null ? null : bmi(avg, heightCm);
  if (index == null) return (null, null);
  final before = prev == null ? null : bmi(prev, heightCm);
  final name = DateFormat.MMMM(
    Localizations.localeOf(context).toLanguageTag(),
  ).format(month.previous.first);
  return (
    index,
    before == null
        ? l('historyNoBefore').replaceAll('{m}', name)
        : l('historyVs')
              .replaceAll('{d}', _signed(context, index - before))
              .replaceAll('{m}', name),
  );
}

class _BmiBlock extends StatelessWidget {
  final double value;

  /// The BMI of the month's average weight, drawn as a dashed mark.
  final double? average;
  final String? averageNote;
  const _BmiBlock({required this.value, this.average, this.averageNote});
  static const lo = 15.0, hi = 35.0;
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final origin = OnboardingScope.maybeOf(context)?.profile?.origin;
    final band = BmiBand.of(value, origin);
    final at = ((value - lo) / (hi - lo)).clamp(0.0, 1.0);
    final avgAt = average == null
        ? null
        : ((average! - lo) / (hi - lo)).clamp(0.0, 1.0);
    final avgText = average == null
        ? null
        : [
            '${l('historyAverageShort')} ${_kg(context, average!)}',
            ?averageNote,
          ].join(' · ');
    const colors = [
      Color(0xffcfe0f3),
      Color(0xff9fc9a8),
      Color(0xffffd7b5),
      Color(0xfff6b39a),
    ];
    final cuts = [lo, ...bmiCuts(origin), hi];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'IMC',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            Text(
              _kg(context, value),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            _Chip(l('bmi_${band.name}')),
          ],
        ),
        const SizedBox(height: 12),
        if (avgText != null) ...[
          // What the dashed mark on the bar is.
          Row(
            children: [
              const _DashMark(),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  avgText,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: context.tf.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            return SizedBox(
              height: 44,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 3,
                    height: 12,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < 4; i++)
                            Expanded(
                              flex: ((cuts[i + 1] - cuts[i]) * 10).round(),
                              child: Container(color: colors[i]),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (avgAt != null)
                    Positioned(
                      left: avgAt * w - 1,
                      top: -4,
                      height: 26,
                      child: const _DashMark(vertical: true),
                    ),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: still ? at : 0, end: at),
                    duration: still
                        ? Duration.zero
                        : const Duration(milliseconds: 1400),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Positioned(
                      left: v * w - 9,
                      top: 0,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: TrainForgeTheme.highlight,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: context.tf.surface,
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                  ),
                  for (final c in cuts)
                    Positioned(
                      top: 24,
                      left: ((c - lo) / (hi - lo)) * w - 14,
                      width: 28,
                      child: Text(
                        NumberFormat(
                          '0.#',
                          Localizations.localeOf(context).toLanguageTag(),
                        ).format(c),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 10, color: context.tf.muted),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        _BmiShortNote(text: l('bmiNoteShort')),
      ],
    );
  }
}

/// One short line about the BMI with "Saiba mais", which opens the full
/// explanation (what it is, who it does not fit, sources) in a sheet.
class _BmiShortNote extends StatelessWidget {
  final String text;
  const _BmiShortNote({required this.text});
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 11.5, color: context.tf.muted),
          ),
        ),
        TextButton(
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          onPressed: () => showBmiAbout(context),
          child: Text(l('learnMore')),
        ),
      ],
    );
  }
}

/// The full BMI explanation, as notes (💡 / ⚠️ / 📚).
Future<void> showBmiAbout(BuildContext context) => showQuickSettings(
  context,
  title: shellLabel(context, 'bmiAboutTitle'),
  rows: (sheet) {
    String l(String k) => shellLabel(sheet, k);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(l('bmiAboutWhat')),
        InfoNote(kind: NoteKind.tip, body: l('bmiAboutWaist')),
        InfoNote(kind: NoteKind.warning, body: l('bmiAboutNotFor')),
        InfoNote(kind: NoteKind.source, body: l('bmiAboutSource')),
      ],
    );
  },
);

/// A weight that counts to its value with one decimal.
class _KgCount extends StatelessWidget {
  final double kg;
  final double size;
  const _KgCount(this.kg, {required this.size});
  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? kg : kg + 2, end: kg),
      duration: still ? Duration.zero : const Duration(milliseconds: 1300),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: _kg(context, v),
              style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            TextSpan(
              text: ' kg',
              style: TextStyle(fontSize: 13, color: context.tf.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Weekly averages as a line drawn from left to right, the last week in
/// orange. [spark] is the
/// small version without labels.
class _WeekLine extends StatelessWidget {
  final List<WeekAverage> weeks;
  final bool spark;
  const _WeekLine({required this.weeks, this.spark = false});
  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? 1 : 0, end: 1),
      duration: still ? Duration.zero : const Duration(milliseconds: 1700),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => CustomPaint(
        size: Size.infinite,
        painter: _LinePainter(
          weeks: weeks,
          points: const [],
          spark: spark,
          t: t,
          green: context.tf.primary,
          grid: context.tf.soft,
          label: context.tf.muted,
          surface: context.tf.surface,
          locale: Localizations.localeOf(context).toLanguageTag(),
          font: DefaultTextStyle.of(context).style.fontFamily,
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<WeekAverage> weeks;
  final List<WeighIn> points;
  final bool spark;
  final double t;
  final Color green, grid, label, surface;
  final String locale;
  final String? font;
  const _LinePainter({
    this.font,
    required this.weeks,
    required this.points,
    required this.spark,
    required this.t,
    required this.green,
    required this.grid,
    required this.label,
    required this.surface,
    required this.locale,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (weeks.length < 2) return;
    final values = [for (final w in weeks) w.kg, for (final p in points) p.kg];
    var lo = values.reduce(math.min), hi = values.reduce(math.max);
    if (hi - lo < 1) {
      final mid = (hi + lo) / 2;
      lo = mid - .5;
      hi = mid + .5;
    }
    final pad = (hi - lo) * .15;
    lo -= pad;
    hi += pad;
    final left = spark ? 4.0 : 30.0, right = size.width - 8;
    final top = 8.0, bottom = size.height - (spark ? 6 : 20);
    final first = weeks.first.monday;
    final span = weeks.last.monday.difference(first).inDays.clamp(1, 1 << 30);
    double x(DateTime d) =>
        (left + (right - left) * d.difference(first).inDays / span).clamp(
          left,
          right,
        );
    double y(double v) => bottom - (bottom - top) * (v - lo) / (hi - lo);
    final text = TextPainter(textDirection: TextDirection.ltr);
    if (!spark) {
      final step = hi - lo > 6 ? 2 : 1;
      for (var v = lo.ceil(); v <= hi; v += step) {
        canvas.drawLine(
          Offset(left, y(v.toDouble())),
          Offset(right, y(v.toDouble())),
          Paint()..color = grid,
        );
        text
          ..text = TextSpan(
            text: '$v',
            style: TextStyle(fontSize: 10, color: label, fontFamily: font),
          )
          ..layout();
        text.paint(canvas, Offset(0, y(v.toDouble()) - 6));
      }
      final date = DateFormat.Md(locale);
      for (final w in [weeks.first, weeks.last]) {
        text
          ..text = TextSpan(
            text: date.format(w.monday),
            style: TextStyle(fontSize: 10, color: label, fontFamily: font),
          )
          ..layout();
        text.paint(
          canvas,
          Offset(
            (x(w.monday) - text.width / 2).clamp(0, size.width - text.width),
            size.height - 13,
          ),
        );
      }
      for (final p in points) {
        canvas.drawCircle(
          Offset(x(p.day), y(p.kg)),
          2.6,
          Paint()..color = green.withValues(alpha: .28 * t),
        );
      }
    }
    final path = Path();
    for (final (i, w) in weeks.indexed) {
      final o = Offset(x(w.monday), y(w.kg));
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    final metric = path.computeMetrics().first;
    final drawn = metric.extractPath(0, metric.length * t);
    if (spark) {
      final area = Path.from(drawn)
        ..lineTo(
          metric.getTangentForOffset(metric.length * t)!.position.dx,
          bottom,
        )
        ..lineTo(left, bottom)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [green.withValues(alpha: .22), green.withValues(alpha: 0)],
          ).createShader(Rect.fromLTRB(left, top, right, bottom)),
      );
    }
    canvas.drawPath(
      drawn,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = spark ? 2.5 : 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = green,
    );
    for (final (i, w) in weeks.indexed) {
      final share = weeks.length == 1 ? 1.0 : i / (weeks.length - 1);
      if (share > t + .001) break;
      final o = Offset(x(w.monday), y(w.kg));
      final lastOne = i == weeks.length - 1;
      if (!spark || lastOne) {
        canvas.drawCircle(
          o,
          lastOne ? 5.5 : 3.6,
          Paint()..color = lastOne ? TrainForgeTheme.highlight : surface,
        );
        if (!lastOne) {
          canvas.drawCircle(
            o,
            3.6,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5
              ..color = green,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.t != t || old.weeks != weeks || old.points != points;
}

/// "Quer um resultado mais certo para a sua origem?": optional chips
/// that only change the BMI bands; once answered, one line says which
/// bands are used, with "Trocar".
class _OriginCard extends StatefulWidget {
  const _OriginCard();
  @override
  State<_OriginCard> createState() => _OriginCardState();
}

class _OriginCardState extends State<_OriginCard> {
  bool editing = false;

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final scope = OnboardingScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    final origin = scope.profile?.origin;
    final muted = TextStyle(fontSize: 12, color: context.tf.muted);
    if (origin != null && !editing) {
      return _Panel(
        onTap: () => setState(() => editing = true),
        child: Row(
          children: [
            const Text('🌍'),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                (lowerBmiOrigins.contains(origin)
                        ? l('originUsingNice')
                        : l('originUsingWho'))
                    .replaceAll('{o}', l('origin_$origin')),
                style: muted,
              ),
            ),
            Text(
              l('originChange'),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: context.tf.primary,
              ),
            ),
          ],
        ),
      );
    }
    // Not answered yet: only the question, why it matters and two equal
    // choices (nothing pre-picked); the list opens on request.
    if (origin == null && !editing) {
      return _Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(
              l('originTitle'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            InfoNote(kind: NoteKind.source, body: l('originHint')),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => scope.saveOrigin('unknown'),
                    child: Text(l('originKeep')),
                  ),
                ),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => editing = true),
                    child: Text(l('originOpen')),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: context.tf.surface,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: context.tf.primary, width: 1.2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(
              l('originTitle'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            InfoNote(kind: NoteKind.source, body: l('originHint')),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final o in bmiOrigins)
                  ChoiceChip(
                    label: Text(l('origin_$o')),
                    selected: o == origin,
                    showCheckmark: false,
                    selectedColor: context.tf.primary,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: o == origin
                          ? context.tf.onPrimary
                          : context.tf.primary,
                    ),
                    onSelected: (_) async {
                      await scope.saveOrigin(o);
                      if (mounted) setState(() => editing = false);
                    },
                  ),
              ],
            ),
            InfoNote(kind: NoteKind.source, body: l('originNote')),
          ],
        ),
      ),
    );
  }
}

/// A small round green "+" for a card's own action; the label is read out
/// and shown on long press.
class CardAddButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const CardAddButton({super.key, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: context.tf.primary,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: 40,
            child: Icon(Icons.add, color: context.tf.onPrimary, size: 22),
          ),
        ),
      ),
    ),
  );
}

class _Panel extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double padding;
  const _Panel({required this.child, this.onTap, this.padding = 14});
  @override
  Widget build(BuildContext context) => Material(
    color: context.tf.surface,
    shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22)),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: EdgeInsets.all(padding), child: child),
    ),
  );
}

class _Chip extends StatelessWidget {
  final String text;
  final bool orange;
  const _Chip(this.text, {this.orange = false});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 2),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: orange
          ? TrainForgeTheme.highlight.withValues(alpha: .16)
          : context.tf.soft,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: orange ? context.tf.warningInk : context.tf.primary,
      ),
    ),
  );
}

/// A short dashed stroke: the mark of a month's average.
class _DashMark extends StatelessWidget {
  final bool vertical;
  const _DashMark({this.vertical = false});
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: vertical ? const Size(2, 26) : const Size(16, 2),
    painter: _Dash(context.tf.primary, vertical),
  );
}

class _Dash extends CustomPainter {
  final Color color;
  final bool vertical;
  const _Dash(this.color, this.vertical);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    final length = vertical ? size.height : size.width;
    for (var d = 0.0; d < length; d += 6) {
      final e = math.min(d + 3.5, length);
      canvas.drawLine(
        vertical ? Offset(1, d) : Offset(d, 1),
        vertical ? Offset(1, e) : Offset(e, 1),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Dash old) =>
      old.color != color || old.vertical != vertical;
}
