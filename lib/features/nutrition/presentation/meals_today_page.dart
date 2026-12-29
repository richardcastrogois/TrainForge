import 'package:trainforge/features/nutrition/domain/energy.dart';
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
import 'package:trainforge/features/food_reference/domain/food_reference.dart';
import 'package:trainforge/features/nutrition/presentation/eating_style_cards.dart';
import 'package:trainforge/features/nutrition/presentation/hydration_card.dart';
import 'package:trainforge/features/nutrition/presentation/meal_plan_page.dart';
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
  final Future<void> Function({
    String? title,
    List<FoodReference> foods,
    Map<String, String> quantities,
  })?
  openPlate;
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

class _Saved {
  final String title;
  final DateTime at;
  final double? kcal;
  const _Saved(this.title, this.at, this.kcal);
}

class _MealsTodayPageState extends State<MealsTodayPage> {
  List<_Saved>? saved;
  int loose = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (saved == null) load();
  }

  Future<void> load() async {
    final diary = widget.diary;
    if (diary is! MealRepository) {
      setState(() => saved = const []);
      return;
    }
    final now = widget.now();
    try {
      final day = await (diary as MealRepository).mealDay(
        localDay(now),
        offsetZone(now),
        locale: foodContentLocale(context),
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

      final looseFood = day.ungroupedEntryIds
          .where((id) => byId[id]?['foodId'] != waterFoodId)
          .length;
      if (!mounted) return;
      setState(() {
        saved = [
          for (final g in day.meals)
            _Saved(
              g.meal.title,
              DateTime.parse(g.meal.occurredAt).toLocal(),
              kcal(g.entryIds),
            ),
        ]..sort((a, b) => a.at.compareTo(b.at));
        loose = looseFood;
      });
    } catch (_) {
      if (mounted) setState(() => saved = const []);
    }
  }

  /// The meal's plan (an example from the Guia); "Registrar o que comi"
  /// opens the plate named after the meal with the plan's foods.
  Future<void> record(String kind) async {
    final open = widget.openPlate;
    if (open == null) {
      widget.openDiary();
      return;
    }
    final title = shellLabel(context, 'meal_$kind');
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (planContext) => withProfileScopes(
          context,
          MealPlanPage(
            kind: kind,
            diary: widget.diary,
            now: widget.now,
            record: (foods, quantities) async {
              Navigator.pop(planContext);
              await open(title: title, foods: foods, quantities: quantities);
              // The plan closed before the plate: read the day again now.
              if (mounted) await load();
            },
          ),
        ),
      ),
    );
    if (mounted) await load();
  }

  static const _icons = {
    'breakfast': Icons.free_breakfast_outlined,
    'morningSnack': Icons.apple,
    'lunch': Icons.restaurant,
    'afternoonSnack': Icons.apple,
    'dinner': Icons.dinner_dining_outlined,
    'supper': Icons.nightlight_outlined,
  };

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final kinds = mealKinds(widget.goal.meals);
    final profile = OnboardingScope.maybeOf(context)?.profile;
    final energy = energyOf(profile, widget.now());
    final list = saved ?? const <_Saved>[];
    final done = <String, _Saved>{};
    final others = <_Saved>[];
    for (final s in list) {
      final kind = mealKindOf(s.title);
      if (kind != null && kinds.contains(kind) && !done.containsKey(kind)) {
        done[kind] = s;
      } else {
        others.add(s);
      }
    }
    String time(DateTime at) =>
        MaterialLocalizations.of(context).formatTimeOfDay(
          TimeOfDay.fromDateTime(at),
          alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
        );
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
            for (final kind in kinds) ...[
              SkeletonFadeIn(
                child: _MealRow(
                  icon: _icons[kind]!,
                  name: l('meal_$kind'),
                  status: done[kind] == null
                      ? [
                          l('mealRecord'),
                          ?mealEstimate(context, kind, energy, profile, kinds),
                        ].join(' · ')
                      : '${time(done[kind]!.at)}'
                            '${done[kind]!.kcal == null ? '' : ' · ${done[kind]!.kcal!.round()} kcal'}',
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
                  status:
                      '${time(s.at)}'
                      '${s.kcal == null ? '' : ' · ${s.kcal!.round()} kcal'}',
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
  final bool done;
  final VoidCallback onTap;
  const _MealRow({
    required this.icon,
    required this.name,
    required this.status,
    required this.done,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: context.tf.surface,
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
