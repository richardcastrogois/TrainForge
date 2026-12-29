import 'package:trainforge/core/l10n/localized_context.dart';
import 'package:trainforge/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:trainforge/shared/widgets/info_note.dart';
import 'package:trainforge/features/nutrition/presentation/food_thumb.dart';
import 'package:trainforge/composition/app_dependency_scope.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/food_reference/domain/food_reference.dart';
import 'package:trainforge/features/food_reference/presentation/food_labels.dart';
import 'package:trainforge/features/food_reference/presentation/food_page.dart';
import 'package:trainforge/features/nutrition/domain/guia_meals.dart';
import 'package:trainforge/features/nutrition/domain/eating_style.dart';
import 'package:trainforge/features/nutrition/domain/regional_foods.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/features/nutrition/domain/nutrition.dart';
import 'package:trainforge/features/nutrition/presentation/eating_style_cards.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';
import 'package:trainforge/shared/widgets/main_action.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';

/// Finds a Guia food in the catalog by its exact TACO name.
Future<FoodReference?> findTaco(FoodRepository repository, String name) async {
  try {
    final page = await repository.list(q: name, sourceId: 'AL-TACO');
    for (final food in page.items) {
      if (food.name == name) return food;
    }
  } catch (_) {}
  return null;
}

const guiaGroupIcons = {
  GuiaGroup.cereals: Icons.rice_bowl_outlined,
  GuiaGroup.beans: Icons.grain,
  GuiaGroup.roots: Icons.spa_outlined,
  GuiaGroup.vegetables: Icons.eco_outlined,
  GuiaGroup.fruits: Icons.apple,
  GuiaGroup.nuts: Icons.park_outlined,
  GuiaGroup.milk: Icons.local_drink_outlined,
  GuiaGroup.meatEggs: Icons.egg_outlined,
  GuiaGroup.drinks: Icons.coffee_outlined,
};

/// One meal's plan: an example from the Guia Alimentar, one food per row
/// with its group, its kcal in 100 g from the source, the amount recorded
/// the last time and "Trocar". "Outra sugestão" moves to the next example;
/// "Registrar o que comi" opens the plate with these foods, each form
/// starting from the last amount (the Guia gives none, so none is assumed
/// for a food never recorded).
class MealPlanPage extends StatefulWidget {
  /// The meal of the day ("breakfast", "lunch", ...).
  final String kind;
  final Future<void> Function(
    List<FoodReference> foods,
    Map<String, String> quantities,
  )
  record;
  final FoodRepository? repository;

  /// The diary, to find the last amount of each food.
  final NutritionRepository? diary;
  final DateTime Function() now;
  const MealPlanPage({
    super.key,
    required this.kind,
    required this.record,
    this.repository,
    this.diary,
    this.now = DateTime.now,
  });

  @override
  State<MealPlanPage> createState() => _MealPlanPageState();
}

class _Row {
  final GuiaGroup group;
  FoodReference? food;
  String name;
  _Row(this.group, this.name, this.food);
}

class _MealPlanPageState extends State<MealPlanPage> {
  late final List<GuiaMeal> examples = guiaMealsFor(_examplesKey);
  int index = 0;
  List<_Row> rows = const [];
  bool loading = true;
  FoodRepository? _repository;

  /// kcal in the source's basis (100 g), by food id; absent when unknown.
  final kcal = <String, String>{};

  /// The last amount recorded (quantity, unit), by food id.
  final last = <String, (String, String)>{};

  /// Days of diary read back for the last amounts (an app rule).
  static const lookBack = 60;

  String get _examplesKey => switch (widget.kind) {
    'breakfast' || 'lunch' || 'dinner' => widget.kind,
    _ => 'snack',
  };

  FoodRepository get repository => _repository ??=
      widget.repository ??
      AppDependencyScope.read(context).createFoodRepository();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (rows.isEmpty && loading) show(0);
  }

  Future<void> show(int i) async {
    setState(() {
      index = i;
      loading = true;
    });
    final meal = examples[i];
    final found = await Future.wait([
      for (final f in meal.foods) findTaco(repository, f.taco),
    ]);
    if (!mounted || index != i) return;
    setState(() {
      rows = [
        for (final (n, f) in meal.foods.indexed)
          _Row(f.group, f.taco, found[n]),
      ];
      loading = false;
    });
    await details([for (final f in found) ?f]);
  }

  /// kcal of each food and its last recorded amount, read after the rows
  /// show so the plan appears at once.
  Future<void> details(List<FoodReference> foods) async {
    for (final food in foods) {
      if (kcal.containsKey(food.id)) continue;
      try {
        final detail = await repository.detail(food);
        for (final n in detail.nutrients) {
          if (n.unit == 'kcal' && n.state == 'numeric' && n.value != null) {
            kcal[food.id] = n.value!;
            break;
          }
        }
      } catch (_) {}
    }
    await lastAmounts(foods.map((f) => f.id).toSet());
    if (mounted) setState(() {});
  }

  Future<void> lastAmounts(Set<String> ids) async {
    final diary = widget.diary;
    final missing = ids.difference(last.keys.toSet());
    if (diary == null || missing.isEmpty) return;
    final now = widget.now();
    for (var d = 0; d < lookBack && missing.isNotEmpty; d++) {
      final day = now.subtract(Duration(days: d));
      String? cursor;
      final items = <Json>[];
      try {
        do {
          final page = await diary.entries(
            localDay(day),
            offsetZone(day),
            cursor: cursor,
          );
          items.addAll(page.items);
          cursor = page.cursor;
        } while (cursor != null);
      } catch (_) {
        return;
      }
      items.sort(
        (a, b) => '${b['occurredAt']}'.compareTo('${a['occurredAt']}'),
      );
      for (final e in items) {
        final id = e['foodId'];
        if (e['deletedAt'] != null || !missing.contains(id)) continue;
        last[id as String] = ('${e['quantity']}', '${e['unit']}');
        missing.remove(id);
      }
    }
  }

  Future<void> swap(int i) async {
    final picked = await Navigator.push<FoodReference>(
      context,
      MaterialPageRoute(
        builder: (_) => SwapFoodPage(
          group: rows[i].group,
          current: rows[i].name,
          repository: repository,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      rows[i].food = picked;
      rows[i].name = picked.name;
    });
    await details([picked]);
  }

  String note(BuildContext context, _Row r) {
    String l(String k) => shellLabel(context, k);
    final food = r.food;
    if (food == null) return l('planNotFound');
    final parts = <String>[
      if (kcal[food.id] != null && food.basisQuantity != null)
        l('planKcal')
            // The source keeps full precision; people read whole kcal.
            .replaceAll(
              '{k}',
              double.tryParse(
                    kcal[food.id]!.replaceAll(',', '.'),
                  )?.round().toString() ??
                  kcal[food.id]!,
            )
            .replaceAll('{b}', '${food.basisQuantity} ${food.basisUnit}'),
      if (last[food.id] != null)
        l('planLast')
            .replaceAll('{q}', last[food.id]!.$1)
            .replaceAll('{u}', last[food.id]!.$2),
    ];
    final source = food.sourceId == 'AL-TACO' ? 'TACO' : food.source.name;
    return parts.isEmpty ? l('planFromTaco') : '${parts.join(' · ')} · $source';
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final locale = foodContentLocale(context);
    final meal = examples[index];
    final ready = [
      for (final r in rows)
        if (r.food != null) r.food!,
    ];
    return FigmaRouteFrame(
      floating: true,
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                20,
                FigmaRouteFrame.floatingTop,
                20,
                12,
              ),
              children: [
                Text(
                  l('meal_${widget.kind}'),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l('planHint'),
                  style: TextStyle(fontSize: 12.5, color: context.tf.muted),
                ),
                const SizedBox(height: 12),
                _Suggestion(
                  caption: meal.caption,
                  position: '${index + 1} / ${examples.length}',
                  missing: meal.missing,
                  onNext: examples.length < 2
                      ? null
                      : () => show((index + 1) % examples.length),
                ),
                const SizedBox(height: 12),
                // The catalog could not be read (first opening still
                // installing, or an error): say so and offer to retry
                // instead of a silent, disabled "Registrar".
                if (!loading && ready.isEmpty) ...[
                  InfoNote(kind: NoteKind.warning, body: l('planNotLoaded')),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => show(index),
                    icon: const Icon(Icons.refresh),
                    label: Text(l('planRetry')),
                  ),
                  const SizedBox(height: 12),
                ],
                if (loading)
                  SkeletonList(label: context.l10n.loadingNutrition, rows: 4)
                else
                  for (final (i, r) in rows.indexed) ...[
                    SkeletonFadeIn(
                      child: _FoodRow(
                        icon: guiaGroupIcons[r.group]!,
                        taco: r.food?.name ?? r.name,
                        sourceId: r.food?.sourceId ?? 'AL-TACO',
                        group: l('guiaGroup_${r.group.name}'),
                        name: r.food?.displayNameFor(locale) ?? r.name,
                        note: note(context, r),
                        fit: FitChip(
                          taco: r.name,
                          known: (r.food?.sourceId ?? 'AL-TACO') == 'AL-TACO',
                        ),
                        onSwap: () => swap(i),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              16 + MediaQuery.paddingOf(context).bottom,
            ),
            child: MainAction(
              label: l('planRecord'),
              icon: Icons.check,
              onPressed: loading || ready.isEmpty
                  ? null
                  : () => widget.record(ready, {
                      for (final f in ready)
                        if (last[f.id] != null &&
                            last[f.id]!.$2 == (f.basisUnit ?? 'g'))
                          f.id: last[f.id]!.$1,
                    }),
            ),
          ),
        ],
      ),
    );
  }
}

class _Suggestion extends StatelessWidget {
  final String caption, position;
  final List<String> missing;
  final VoidCallback? onNext;
  const _Suggestion({
    required this.caption,
    required this.position,
    required this.missing,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: context.tf.soft,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(
          children: [
            Icon(Icons.menu_book_outlined, color: context.tf.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${l('planFromGuia')} · $position',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: context.tf.primary,
                    ),
                  ),
                  Text(
                    caption,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  if (missing.isNotEmpty)
                    Text(
                      l('planMissing').replaceAll('{f}', missing.join(', ')),
                      style: TextStyle(fontSize: 11.5, color: context.tf.muted),
                    ),
                ],
              ),
            ),
            if (onNext != null)
              IconButton(
                tooltip: l('planNext'),
                onPressed: onNext,
                icon: Icon(Icons.autorenew, color: context.tf.primary),
              ),
          ],
        ),
      ),
    );
  }
}

class _FoodRow extends StatelessWidget {
  final IconData icon;
  final String group, name, note, taco, sourceId;
  final VoidCallback onSwap;

  /// How the food fits "Seu jeito de comer".
  final Widget fit;
  const _FoodRow({
    required this.icon,
    required this.taco,
    required this.sourceId,
    required this.group,
    required this.name,
    required this.note,
    required this.onSwap,
    this.fit = const SizedBox.shrink(),
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: context.tf.surface,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(18)),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      child: Row(
        children: [
          FoodThumb(tacoName: taco, sourceId: sourceId, icon: icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10.5,
                    letterSpacing: .4,
                    fontWeight: FontWeight.w800,
                    color: context.tf.muted,
                  ),
                ),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  note,
                  style: TextStyle(fontSize: 11.5, color: context.tf.muted),
                ),
                fit,
              ],
            ),
          ),
          TextButton.icon(
            onPressed: onSwap,
            icon: const Icon(Icons.swap_horiz, size: 18),
            label: Text(shellLabel(context, 'planSwap')),
            style: TextButton.styleFrom(
              foregroundColor: context.tf.warningInk,
              minimumSize: const Size(48, 48),
            ),
          ),
        ],
      ),
    ),
  );
}

/// "Trocar": other foods of the same Guia group, and the whole catalog.
class SwapFoodPage extends StatefulWidget {
  final GuiaGroup group;
  final String current;
  final FoodRepository repository;
  const SwapFoodPage({
    super.key,
    required this.group,
    required this.current,
    required this.repository,
  });

  @override
  State<SwapFoodPage> createState() => _SwapFoodPageState();
}

class _SwapFoodPageState extends State<SwapFoodPage> {
  List<FoodReference>? options;

  @override
  void initState() {
    super.initState();
    // Reads the profile scope, so it runs after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) load();
    });
  }

  Future<void> load() async {
    final profile = OnboardingScope.maybeOf(context)?.profile;
    final regions = profile?.homeRegions ?? const <String>{};
    final styles = profile?.eatingStyle ?? const <String>{};
    final avoid = profile?.avoidFoods ?? const <String>{};
    // Home foods first, then the Guia's; foods that do not fit the
    // person's choices go last (still there: nothing is hidden).
    final seen = <String>{};
    final names = [
      for (final f in [
        ...homeFoodsIn(regions, widget.group),
        ...guiaFoodsIn(widget.group),
      ])
        if (seen.add(f.taco)) f.taco,
    ];
    bool fits(String taco) =>
        worstFit(styles, taco, avoid: avoid)?.$1 != Fit.conflict;
    names.sort((a, b) => (fits(a) ? 0 : 1) - (fits(b) ? 0 : 1));
    final found = await Future.wait([
      for (final n in names) findTaco(widget.repository, n),
    ]);
    if (!mounted) return;
    setState(() {
      home = regions;
      options = [for (final f in found) ?f];
    });
  }

  Set<String> home = const {};

  Future<void> searchAll() async {
    final picked = await Navigator.push<FoodReference>(
      context,
      MaterialPageRoute(
        builder: (_) => const FoodPage(selectForConsumption: true),
      ),
    );
    if (picked != null && mounted) Navigator.pop(context, picked);
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final locale = foodContentLocale(context);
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
            l('planSwapTitle'),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            l('planSwapHint').replaceAll(
              '{g}',
              l('guiaGroup_${widget.group.name}').toLowerCase(),
            ),
            style: TextStyle(fontSize: 12.5, color: context.tf.muted),
          ),
          const SizedBox(height: 12),
          Material(
            color: context.tf.soft,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: searchAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Icon(Icons.search, color: context.tf.primary),
                    const SizedBox(width: 10),
                    Text(
                      l('planSearchAll'),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: context.tf.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (options == null)
            SkeletonList(label: context.l10n.loadingFood, rows: 6)
          else if (options!.isEmpty) ...[
            InfoNote(kind: NoteKind.warning, body: l('planNotLoaded')),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                setState(() => options = null);
                load();
              },
              icon: const Icon(Icons.refresh),
              label: Text(l('planRetry')),
            ),
          ] else
            for (final food in options!) ...[
              Material(
                color: context.tf.surface,
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: FoodThumb(
                    tacoName: food.name,
                    sourceId: food.sourceId,
                    icon: guiaGroupIcons[widget.group]!,
                    size: 44,
                  ),
                  title: Text(
                    food.displayNameFor(locale),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Wrap(
                    spacing: 6,
                    children: [
                      if (isHomeFood(home, food.name))
                        HomeFoodChip(label: l('homeFoodChip')),
                      FitChip(
                        taco: food.name,
                        known: food.sourceId == 'AL-TACO',
                      ),
                    ],
                  ),
                  trailing: food.name == widget.current
                      ? Icon(Icons.check_circle, color: context.tf.primary)
                      : Icon(Icons.add_circle_outline, color: context.tf.muted),
                  onTap: () => Navigator.pop(context, food),
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}
