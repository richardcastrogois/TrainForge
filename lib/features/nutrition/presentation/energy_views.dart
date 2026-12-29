import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/body/presentation/body_views.dart';
import 'package:trainforge/features/nutrition/domain/energy.dart';
import 'package:trainforge/features/nutrition/domain/food_goals.dart';
import 'package:trainforge/features/nutrition/presentation/meal_ring.dart';
import 'package:trainforge/features/onboarding/body_reference_sheet.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';
import 'package:trainforge/shared/widgets/info_note.dart';
import 'package:trainforge/shared/widgets/quick_settings.dart';
import 'package:trainforge/shared/widgets/scoped_route.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';
import 'package:trainforge/shared/widgets/ui_scale.dart';

/// The weight used in the equation: the last weigh-in, else the first
/// answer.
double? currentWeight(OnboardingProfile? p) {
  if (p == null) return null;
  if (p.weighIns.isNotEmpty) return p.weighIns.last.kg;
  return p.weightKg?.toDouble();
}

/// The day's energy for the person on screen, or null while something is
/// missing (see [missingForEnergy]).
DayEnergy? energyOf(OnboardingProfile? p, DateTime now) => _young(p, now)
    ? null
    : dayEnergy(
        body: p?.bodyReference,
        age: ageFrom(p?.birthYear, now),
        heightCm: p?.heightCm,
        weightKg: currentWeight(p),
        activity: p?.activity,
      );

/// Label keys of what the equation still needs, in asking order.
List<String> missingForEnergy(OnboardingProfile? p) => [
  if (p?.bodyReference == null) 'energyNeedTable',
  if (p?.heightCm == null) 'energyNeedHeight',
  if (currentWeight(p) == null) 'energyNeedWeight',
  if (p?.birthYear == null) 'energyNeedYear',
  if (p?.activity == null) 'energyNeedActivity',
];

/// The meals of the person's plan (4 or 5).
List<String> planKinds(OnboardingProfile? p) =>
    mealKinds((FoodGoal.fromId(p?.foodGoal) ?? FoodGoal.eatBetter).meals);

/// The person's split of the day (the PAT one until they pick another).
Map<String, double> sharesOf(OnboardingProfile? p, List<String> kinds) =>
    mealShares(kinds, split: p?.mealSplit, custom: p?.mealPercents);

bool _followsPat(OnboardingProfile? p) =>
    p?.mealSplit == null || p?.mealSplit == 'pat';

String _kcal(BuildContext context, int v) => NumberFormat.decimalPattern(
  Localizations.localeOf(context).toLanguageTag(),
).format(v);

/// "cerca de 320–430 kcal" (PAT) or "cerca de 400 kcal" (own split) for
/// one meal, or null without the day's energy.
String? mealEstimate(
  BuildContext context,
  String kind,
  DayEnergy? day,
  OnboardingProfile? p,
  List<String> kinds,
) {
  if (day == null) return null;
  final (lo, hi) = mealTarget(
    kind,
    day.kcal,
    sharesOf(p, kinds),
    pat: _followsPat(p),
  );
  final l = shellLabel(context, 'mealEstimate');
  return lo == hi
      ? shellLabel(
          context,
          'mealEstimateOne',
        ).replaceAll('{a}', _kcal(context, lo))
      : l
            .replaceAll('{a}', _kcal(context, lo))
            .replaceAll('{b}', _kcal(context, hi));
}

bool _young(OnboardingProfile? p, DateTime now) =>
    p?.birthYear != null && !isAdult(p!.birthYear!, now);

/// Opens Energia do dia; the first time, the questions come first.
Future<void> openEnergy(BuildContext context) async {
  final p = OnboardingScope.maybeOf(context)?.profile;
  if (p?.birthYear == null ||
      p?.activity == null ||
      _young(p, DateTime.now())) {
    final done = await pushWithProfile<bool>(
      context,
      const EnergyQuestionsPage(steps: ['year', 'activity', 'split']),
    );
    if (done != true || !context.mounted) return;
    if (_young(OnboardingScope.maybeOf(context)?.profile, DateTime.now())) {
      return;
    }
  }
  await pushWithProfile<void>(context, const EnergyPage());
}

/// "Energia do dia" at the top of today's meals: the number with its
/// margin, or an invitation to answer. Only with the health-data consent.
class EnergyCard extends StatelessWidget {
  final DateTime Function() now;
  const EnergyCard({super.key, this.now = DateTime.now});

  @override
  Widget build(BuildContext context) {
    if (!bodyAllowed(context)) return const SizedBox.shrink();
    String l(String k) => shellLabel(context, k);
    final p = OnboardingScope.maybeOf(context)?.profile;
    final day = energyOf(p, now());
    final young = _young(p, now());
    final kinds = planKinds(p);
    final shares = sharesOf(p, kinds);
    return Material(
      color: context.tf.surface,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openEnergy(context),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            spacing: 12,
            children: [
              MealSplitRing(
                size: 58,
                slices: [for (final k in kinds) (k, shares[k]!, day != null)],
                child: const Text('⚡', style: TextStyle(fontSize: 18)),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      l(day == null ? 'energyAsk' : 'energyTitle'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      day != null
                          ? l(
                              'energyValue',
                            ).replaceAll('{k}', _kcal(context, day.kcal))
                          : young
                          ? l('energyUnder19')
                          : l('energyAskShort'),
                      style: TextStyle(
                        fontSize: day == null ? 12.5 : 18,
                        fontWeight: day == null
                            ? FontWeight.w400
                            : FontWeight.w800,
                        color: day == null
                            ? context.tf.muted
                            : context.tf.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: context.tf.primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Energia do dia: the coloured ring of the meals with the day's kcal in
/// the middle, one tile per meal, the margin and the sources. ⚙️ changes
/// the answers and the split.
class EnergyPage extends StatelessWidget {
  final DateTime Function() now;
  const EnergyPage({super.key, this.now = DateTime.now});

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final p = OnboardingScope.maybeOf(context)?.profile;
    final day = energyOf(p, now());
    final kinds = planKinds(p);
    final shares = sharesOf(p, kinds);
    final percents = sharePercents(shares);
    final split = p?.mealSplit ?? 'pat';
    final missing = missingForEnergy(p);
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
            title: l('energyTitle'),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            onSettings: () => showEnergySettings(context),
          ),
          const SizedBox(height: 12),
          if (day == null) ...[
            InfoNote(
              kind: NoteKind.tip,
              body: l(
                'energyMissing',
              ).replaceAll('{x}', missing.map(l).join(', ')),
            ),
            if (p?.bodyReference == null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => showBodyReferenceSheet(context),
                icon: const Icon(Icons.accessibility_new),
                label: Text(l('energyPickTable')),
              ),
            ],
            if (p?.heightCm == null || currentWeight(p) == null) ...[
              const SizedBox(height: 8),
              InfoNote(kind: NoteKind.tip, body: l('energyNeedBody')),
            ],
          ] else ...[
            Center(
              child: MealSplitRing(
                size: context.ui(230),
                slices: [for (final k in kinds) (k, shares[k]!, true)],
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _kcal(context, day.kcal),
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      l('energyCenter'),
                      style: TextStyle(fontSize: 12, color: context.tf.muted),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l('energyMargin').replaceAll('{e}', '${day.error}'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: context.tf.muted),
            ),
            const SizedBox(height: 14),
            // Two per row; each tile grows with its text (large fonts).
            LayoutBuilder(
              builder: (context, box) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final k in kinds)
                    SizedBox(
                      width: (box.maxWidth - 8) / 2,
                      child: _MealTile(
                        kind: k,
                        name: l('meal_$k'),
                        kcal: mealEstimate(context, k, day, p, kinds)!,
                        share: l(
                          'energyOfDay',
                        ).replaceAll('{p}', '${percents[k]}'),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              l('energySplitNow').replaceAll('{s}', l('split_$split')),
              style: TextStyle(fontSize: 12.5, color: context.tf.muted),
            ),
          ],
          const SizedBox(height: 12),
          InfoNote(
            kind: NoteKind.source,
            body: split == 'pat' || split == 'custom' && day == null
                ? l('energySource')
                : '${l('energySource')} ${l('splitNote')}',
          ),
          const SizedBox(height: 8),
          InfoNote(kind: NoteKind.warning, body: l('energyCare')),
        ],
      ),
    );
  }
}

class _MealTile extends StatelessWidget {
  final String kind, name, kcal, share;
  const _MealTile({
    required this.kind,
    required this.name,
    required this.kcal,
    required this.share,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: (mealColors[kind] ?? context.tf.soft).withValues(alpha: .28),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '${mealEmojis[kind] ?? ''} $name',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            kcal,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: context.tf.primary,
            ),
          ),
        ),
        Text(share, style: TextStyle(fontSize: 11.5, color: context.tf.muted)),
      ],
    ),
  );
}

/// ⚙️ of Energia do dia: birth year, activity, the split and the body
/// table, each opening its own question.
Future<void> showEnergySettings(BuildContext context) {
  String l(String k) => shellLabel(context, k);
  return showQuickSettings(
    context,
    title: l('quickEnergyTitle'),
    rows: (sheet) {
      final p = OnboardingScope.maybeOf(sheet)?.profile;
      Future<void> ask(String step) =>
          pushWithProfile<bool>(sheet, EnergyQuestionsPage(steps: [step]));
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          QuickSettingRow(
            emoji: '🎂',
            tint: context.tf.yellow,
            title: l('energyYear'),
            value: p?.birthYear?.toString() ?? l('aboutNone'),
            onTap: () => ask('year'),
          ),
          QuickSettingRow(
            emoji: _activityEmojis[p?.activity] ?? '🚶',
            tint: TrainForgeTheme.accent,
            title: l('energyActivity'),
            value: p?.activity == null
                ? l('aboutNone')
                : l('activity_${p!.activity}'),
            onTap: () => ask('activity'),
          ),
          QuickSettingRow(
            emoji: '🍽️',
            tint: context.tf.nutrition,
            title: l('energySplitTitle'),
            value: l('split_${p?.mealSplit ?? 'pat'}'),
            onTap: () => ask('split'),
          ),
          QuickSettingRow(
            emoji: '🧍',
            tint: context.tf.blue,
            title: l('aboutTable'),
            value: p?.bodyReference == null
                ? l('aboutNone')
                : l('aboutTable_${p!.bodyReference}'),
            onTap: () => showBodyReferenceSheet(sheet),
          ),
        ],
      );
    },
  );
}

const _activityEmojis = {
  'inactive': '🛋️',
  'lowActive': '🚶',
  'active': '🏃',
  'veryActive': '🏋️',
};

const _splitEmojis = {
  'pat': '⚖️',
  'breakfast': '🌅',
  'lightDinner': '🌙',
  'equal': '🟰',
  'custom': '✎',
};

/// The questions of Energia do dia, one per screen like the first
/// questions: birth year (a wheel), activity (four tiles) and how to split
/// the day (four ready ways or "Do meu jeito" with − / +). Pops true once
/// the answers are saved.
class EnergyQuestionsPage extends StatefulWidget {
  final List<String> steps;
  const EnergyQuestionsPage({super.key, required this.steps});
  @override
  State<EnergyQuestionsPage> createState() => _EnergyQuestionsPageState();
}

class _EnergyQuestionsPageState extends State<EnergyQuestionsPage> {
  late final OnboardingProfile? start = OnboardingScope.maybeOf(
    context,
  )?.profile;
  late final int thisYear = DateTime.now().year;
  late int year = start?.birthYear ?? thisYear - 30;
  late String? activity = start?.activity;
  late String split = start?.mealSplit ?? 'pat';
  late final List<String> kinds = planKinds(start);
  late Map<String, int> percents = start?.mealPercents.length == kinds.length
      ? Map.of(start!.mealPercents)
      : sharePercents(mealShares(kinds));
  int step = 0;
  late final wheel = FixedExtentScrollController(
    initialItem: (thisYear - youngestAge) - year,
  );

  @override
  void dispose() {
    wheel.dispose();
    super.dispose();
  }

  String get current => widget.steps[step];
  bool get young => !isAdult(year, DateTime.now());

  /// Under 19 there is no equation to ask activity or a split for.
  bool get last =>
      step == widget.steps.length - 1 || current == 'year' && young;

  Future<void> next() async {
    if (current == 'activity' && activity == null) return;
    if (!last) {
      setState(() => step++);
      return;
    }
    final scope = OnboardingScope.maybeOf(context)!;
    if (widget.steps.contains('year') || widget.steps.contains('activity')) {
      await scope.saveEnergy(year, activity ?? start?.activity ?? 'inactive');
    }
    if (widget.steps.contains('split') && !young) {
      await scope.saveMealSplit(split, split == 'custom' ? percents : null);
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final question = switch (current) {
      'year' => l('energyStepYear'),
      'activity' => l('energyStepActivity'),
      _ => l('energyStepSplit'),
    };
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
          if (widget.steps.length > 1)
            Row(
              spacing: 6,
              children: [
                for (var i = 0; i < widget.steps.length; i++)
                  Expanded(
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: i <= step ? context.tf.primary : context.tf.soft,
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 18),
          Text(
            question,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          switch (current) {
            'year' => _yearWheel(context),
            'activity' => _tiles(
              context,
              [
                for (final a in activityLevels)
                  (
                    a,
                    _activityEmojis[a]!,
                    l('activity_$a'),
                    l('activityHow_$a'),
                  ),
              ],
              activity,
              (a) => setState(() => activity = a),
            ),
            _ => _splitStep(context),
          },
          const SizedBox(height: 18),
          FilledButton(
            onPressed: current == 'activity' && activity == null ? null : next,
            child: Text(l(last ? 'energySave' : 'energyNext')),
          ),
        ],
      ),
    );
  }

  Widget _yearWheel(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final first = thisYear - youngestAge;
    return Column(
      children: [
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: context.tf.surface,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              IgnorePointer(
                child: Container(
                  height: 48,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: TrainForgeTheme.accent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              ListWheelScrollView.useDelegate(
                key: const Key('energy-year'),
                controller: wheel,
                itemExtent: 48,
                diameterRatio: 1.6,
                physics: const FixedExtentScrollPhysics(),
                onSelectedItemChanged: (i) => setState(() => year = first - i),
                childDelegate: ListWheelChildBuilderDelegate(
                  childCount: 100,
                  builder: (context, i) => Center(
                    child: Text(
                      '${first - i}',
                      style: TextStyle(
                        fontSize: first - i == year ? 24 : 18,
                        fontWeight: first - i == year
                            ? FontWeight.w900
                            : FontWeight.w600,
                        color: first - i == year
                            ? TrainForgeTheme.ink
                            : context.tf.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        young
            ? InfoNote(kind: NoteKind.warning, body: l('energyUnder19'))
            : InfoNote(kind: NoteKind.tip, body: l('energyYearHint')),
      ],
    );
  }

  Widget _splitStep(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        _tiles(
          context,
          [
            for (final s in [...splitPresets, 'custom'])
              (s, _splitEmojis[s]!, l('split_$s'), l('splitHow_$s')),
          ],
          split,
          (s) => setState(() => split = s),
        ),
        if (split == 'custom')
          for (final k in kinds)
            QuickSettingRow(
              emoji: mealEmojis[k] ?? '',
              tint: (mealColors[k] ?? context.tf.soft).withValues(alpha: .35),
              title: l('meal_$k'),
              value: l('energyOfDay').replaceAll('{p}', '${percents[k]}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton.filledTonal(
                    tooltip: l('energyLess'),
                    onPressed: () =>
                        setState(() => percents = nudgeShare(percents, k, -1)),
                    icon: const Icon(Icons.remove),
                  ),
                  IconButton.filledTonal(
                    tooltip: l('energyMore'),
                    onPressed: () =>
                        setState(() => percents = nudgeShare(percents, k, 1)),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
        InfoNote(kind: NoteKind.source, body: l('splitNote')),
      ],
    );
  }

  Widget _tiles(
    BuildContext context,
    List<(String, String, String, String)> items,
    String? selected,
    ValueChanged<String> pick,
  ) => LayoutBuilder(
    builder: (context, box) {
      final width = (box.maxWidth - 10) / 2;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final (id, emoji, title, how) in items)
            SizedBox(
              width: width,
              child: Material(
                color: id == selected ? context.tf.soft : context.tf.surface,
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: id == selected
                        ? context.tf.primary
                        : Colors.transparent,
                    width: 2,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => pick(id),
                  child: Semantics(
                    selected: id == selected,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Text(emoji, style: const TextStyle(fontSize: 26)),
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            how,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: context.tf.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
