import 'package:trainforge/features/nutrition/domain/energy.dart';
import 'package:trainforge/shared/widgets/info_note.dart';
import 'package:trainforge/shared/widgets/quick_settings.dart';
import 'package:trainforge/features/nutrition/presentation/energy_views.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/shared/widgets/scoped_route.dart';
import 'package:trainforge/core/l10n/localized_context.dart';
import 'package:trainforge/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/food_reference/presentation/food_labels.dart';
import 'package:trainforge/features/nutrition/domain/day_meals.dart';
import 'package:trainforge/features/nutrition/domain/food_goals.dart';
import 'package:trainforge/features/nutrition/domain/meals.dart';
import 'package:trainforge/features/nutrition/domain/nutrition.dart';
import 'package:trainforge/features/nutrition/presentation/eating_style_cards.dart';
import 'package:trainforge/features/nutrition/presentation/meal_draft_page.dart'
    show OpenPlate;
import 'package:trainforge/features/nutrition/presentation/nutrition_forms.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';

/// The meals of a day for a goal, in the usual order. The person records
/// them in any order: nothing is locked and none is named by the clock.

/// The kind a saved meal stands for, by its title in any app language;
/// null for a meal with another name.
String? mealKindOf(String title) {
  final t = title.trim().toLowerCase();
  for (final kind in const [
    'breakfast',
    'morningSnack',
    'lunch',
    'afternoonSnack',
    'dinner',
    'supper',
  ]) {
    if (shellLabelsEverywhere('meal_$kind').any((n) => n.toLowerCase() == t)) {
      return kind;
    }
  }
  return null;
}

/// "Refeições de hoje": one row per meal of the goal. A row is done once a
/// meal with its name was saved today; a pending row opens the plate with
/// that name. Meals with other names and loose entries are listed below.
class MealsTodayPage extends StatefulWidget {
  final FoodGoal goal;
  final NutritionRepository? diary;
  final DateTime Function() now;
  final OpenPlate? openPlate;
  final VoidCallback openDiary;
  const MealsTodayPage({
    super.key,
    required this.goal,
    required this.diary,
    required this.now,
    required this.openPlate,
    required this.openDiary,
  });

  @override
  State<MealsTodayPage> createState() => _MealsTodayPageState();
}

/// A meal already saved today.
class SavedMeal {
  final String title;
  final DateTime at;
  final double? kcal;
  const SavedMeal(this.title, this.at, this.kcal);
}

/// Today's saved meals (oldest first) and how many foods were recorded
/// outside a meal; null when the diary could not be read (not an empty day).
Future<(List<SavedMeal>, int)?> readDayMeals(
  NutritionRepository? diary,
  DateTime now, {
  required String locale,
}) async {
  if (diary is! MealRepository) return (const <SavedMeal>[], 0);
  try {
    final day = await (diary as MealRepository).mealDay(
      localDay(now),
      offsetZone(now),
      locale: locale,
    );
    final byId = {for (final e in day.entries) e['id']: e};
    double? kcal(List<String> ids) {
      var total = 0.0;
      for (final id in ids) {
        final value = byId[id] == null ? null : entryKcal(byId[id]!);
        if (value == null) return null;
        total += value;
      }
      return total;
    }

    return (
      [
        for (final g in day.meals)
          SavedMeal(
            g.meal.title,
            DateTime.parse(g.meal.occurredAt).toLocal(),
            kcal(g.entryIds),
          ),
      ]..sort((a, b) => a.at.compareTo(b.at)),
      day.ungroupedEntryIds
          .where((id) => byId[id]?['foodId'] != waterFoodId)
          .length,
    );
  } catch (_) {
    return null;
  }
}

/// The meals of the plan already saved, by kind (the first of each), and
/// the others.
(Map<String, SavedMeal>, List<SavedMeal>) splitByKind(
  List<SavedMeal> saved,
  List<String> kinds,
) {
  final done = <String, SavedMeal>{}, others = <SavedMeal>[];
  for (final s in saved) {
    final kind = mealKindOf(s.title);
    if (kind != null && kinds.contains(kind) && !done.containsKey(kind)) {
      done[kind] = s;
    } else {
      others.add(s);
    }
  }
  return (done, others);
}

String _savedLine(BuildContext context, SavedMeal meal) {
  final time = MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay.fromDateTime(meal.at),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return meal.kcal == null ? time : '$time · ${meal.kcal!.round()} kcal';
}

const _mealIcons = {
  'breakfast': Icons.free_breakfast_outlined,
  'morningSnack': Icons.apple,
  'lunch': Icons.restaurant,
  'afternoonSnack': Icons.apple,
  'dinner': Icons.dinner_dining_outlined,
  'supper': Icons.nightlight_outlined,
};

/// "O que você vai registrar?": the meal comes first, so that every way of
/// recording ends on the same plate. The one of this time is marked; any can
/// be picked, also twice.
class MealChoicePage extends StatefulWidget {
  final FoodGoal goal;
  final NutritionRepository? diary;
  final DateTime Function() now;
  const MealChoicePage({
    super.key,
    required this.goal,
    required this.diary,
    required this.now,
  });

  /// The kind picked, or `(null)` for another meal; null when closed.
  static Future<({String? kind})?> pick(
    BuildContext context, {
    required FoodGoal goal,
    required NutritionRepository? diary,
    required DateTime Function() now,
  }) => pushWithProfile<({String? kind})>(
    context,
    MealChoicePage(goal: goal, diary: diary, now: now),
  );

  @override
  State<MealChoicePage> createState() => _MealChoicePageState();
}

class _MealChoicePageState extends State<MealChoicePage> {
  Map<String, SavedMeal> done = const {};
  late final kinds = mealKinds(widget.goal.meals);
  bool _read = false, unread = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_read) return;
    _read = true;
    readDayMeals(
      widget.diary,
      widget.now(),
      locale: foodContentLocale(context),
    ).then((value) {
      if (!mounted) return;
      setState(() {
        unread = value == null;
        done = splitByKind(value?.$1 ?? const [], kinds).$1;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final current = mealSlotAt(widget.now());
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
            l('chooseMealTitle'),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          if (unread) ...[
            InfoNote(kind: NoteKind.warning, body: l('mealsUnread')),
            const SizedBox(height: 10),
          ],
          for (final kind in kinds) ...[
            _MealRow(
              icon: _mealIcons[kind]!,
              name: l('meal_$kind'),
              status: done[kind] != null
                  ? '${_savedLine(context, done[kind]!)} · ${l('mealAddMore')}'
                  : kind == current
                  ? l('mealNow')
                  : '',
              done: done[kind] != null,
              marked: kind == current,
              onTap: () => Navigator.pop(context, (kind: kind)),
            ),
            const SizedBox(height: 10),
          ],
          _MealRow(
            icon: Icons.restaurant_menu,
            name: l('mealOtherTitle'),
            status: l('mealOtherHint'),
            done: false,
            onTap: () => Navigator.pop(context, (kind: null)),
          ),
        ],
      ),
    );
  }
}

class _MealsTodayPageState extends State<MealsTodayPage> {
  List<SavedMeal>? saved;
  int loose = 0;
  bool unread = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (saved == null) load();
  }

  Future<void> load() async {
    final day = await readDayMeals(
      widget.diary,
      widget.now(),
      locale: foodContentLocale(context),
    );
    if (!mounted) return;
    setState(() {
      unread = day == null;
      saved = day?.$1 ?? const [];
      loose = day?.$2 ?? 0;
    });
  }

  /// The plate named after the meal, already with an example from the Guia.
  Future<void> record(String kind) async {
    final open = widget.openPlate;
    if (open == null) {
      widget.openDiary();
      return;
    }
    await open(
      title: shellLabel(context, 'meal_$kind'),
      kind: kind,
      suggest: true,
    );
    if (mounted) await load();
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final kinds = mealKinds(widget.goal.meals);
    final profile = OnboardingScope.maybeOf(context)?.profile;
    final energy = energyOf(profile, widget.now());
    final (done, others) = splitByKind(saved ?? const [], kinds);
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
            title: l('mealsToday'),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            onSettings: () => showQuickSettings(
              context,
              title: l('quickMealsTitle'),
              rows: (sheet) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  FastingCard(now: widget.now, expanded: true),
                  const EatingStyleCard(expanded: true),
                  const HomeFoodsCard(),
                  const FoodPackCard(),
                  QuickSettingRow(
                    emoji: '⚡',
                    tint: TrainForgeTheme.accent,
                    title: l('energyTitle'),
                    value: profile?.birthYear == null
                        ? l('aboutNone')
                        : '${profile!.birthYear} · ${l('activity_${profile.activity}')}',
                    onTap: () => openEnergy(sheet),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          EnergyCard(now: widget.now),
          // Once answered, fasting and eating style move to ⚙️.
          if (profile?.fastAnswer == null) ...[
            const SizedBox(height: 10),
            FastingCard(now: widget.now),
          ],
          if (profile?.restrictAnswer == null) ...[
            const SizedBox(height: 10),
            const EatingStyleCard(),
          ],
          if (widget.diary != null) ...[
            const SizedBox(height: 10),
            OwnDishCard(
              onTap: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => OwnFoodFormPage(repository: widget.diary!),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (saved == null)
            SkeletonList(label: context.l10n.loadingNutrition, rows: 4)
          else ...[
            if (unread) ...[
              InfoNote(kind: NoteKind.warning, body: l('mealsUnread')),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: load,
                icon: const Icon(Icons.refresh),
                label: Text(l('planRetry')),
              ),
              const SizedBox(height: 8),
            ],
            for (final kind in kinds) ...[
              SkeletonFadeIn(
                child: _MealRow(
                  icon: _mealIcons[kind]!,
                  name: l('meal_$kind'),
                  status: done[kind] == null
                      ? [
                          l('mealRecord'),
                          ?mealEstimate(context, kind, energy, profile, kinds),
                        ].join(' · ')
                      : _savedLine(context, done[kind]!),
                  done: done[kind] != null,
                  onTap: done[kind] == null
                      ? () => record(kind)
                      : widget.openDiary,
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (others.isNotEmpty || loose > 0) ...[
              const SizedBox(height: 8),
              Text(
                l('mealsOther'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              for (final s in others) ...[
                _MealRow(
                  icon: Icons.restaurant_menu,
                  name: s.title.isEmpty ? context.l10n.mealUnnamed : s.title,
                  status: _savedLine(context, s),
                  done: true,
                  onTap: widget.openDiary,
                ),
                const SizedBox(height: 8),
              ],
              if (loose > 0)
                _MealRow(
                  icon: Icons.list_alt,
                  name: l('mealsLoose').replaceAll('{n}', '$loose'),
                  status: l('mealsLooseHint'),
                  done: true,
                  onTap: widget.openDiary,
                ),
            ],
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                color: context.tf.soft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: context.tf.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l('mealsFlexible'),
                        style: const TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MealRow extends StatelessWidget {
  final IconData icon;
  final String name, status;
  final bool done, marked;
  final VoidCallback onTap;
  const _MealRow({
    required this.icon,
    required this.name,
    required this.status,
    required this.done,
    this.marked = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: marked ? context.tf.accent : context.tf.surface,
    shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(18)),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: done ? context.tf.primary : context.tf.soft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                done ? Icons.check : icon,
                size: 20,
                color: done ? context.tf.onPrimary : context.tf.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (status.isNotEmpty)
                    Text(
                      status,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: done ? FontWeight.w400 : FontWeight.w700,
                        color: done ? context.tf.muted : context.tf.primary,
                      ),
                    ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: context.tf.muted),
          ],
        ),
      ),
    ),
  );
}
