import 'package:flutter/material.dart';
import 'package:trainforge/composition/app_dependency_scope.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/food_reference/domain/food_reference.dart';
import 'package:trainforge/features/food_reference/presentation/food_labels.dart';
import 'package:trainforge/features/food_reference/presentation/food_page.dart';
import 'package:trainforge/features/nutrition/domain/guia_meals.dart';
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
/// with its group and "Trocar". "Outra sugestão" moves to the next example;
/// "Registrar o que comi" opens the plate with these foods, where the
/// person enters each amount (the Guia gives none).
class MealPlanPage extends StatefulWidget {
  /// The meal of the day ("breakfast", "lunch", ...).
  final String kind;
  final Future<void> Function(List<FoodReference> foods) record;
  final FoodRepository? repository;
  const MealPlanPage({
    super.key,
    required this.kind,
    required this.record,
    this.repository,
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
                if (loading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  for (final (i, r) in rows.indexed) ...[
                    _FoodRow(
                      icon: guiaGroupIcons[r.group]!,
                      group: l('guiaGroup_${r.group.name}'),
                      name: r.food?.displayNameFor(locale) ?? r.name,
                      note: r.food == null
                          ? l('planNotFound')
                          : r.food!.sourceId == 'AL-TACO'
                          ? l('planFromTaco')
                          : r.food!.source.name,
                      onSwap: () => swap(i),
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
                  : () => widget.record(ready),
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
  final String group, name, note;
  final VoidCallback onSwap;
  const _FoodRow({
    required this.icon,
    required this.group,
    required this.name,
    required this.note,
    required this.onSwap,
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
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: context.tf.soft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: context.tf.primary),
          ),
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
              ],
            ),
          ),
          TextButton.icon(
            onPressed: onSwap,
            icon: const Icon(Icons.swap_horiz, size: 18),
            label: Text(shellLabel(context, 'planSwap')),
            style: TextButton.styleFrom(
              foregroundColor: TrainForgeTheme.highlight,
              minimumSize: const Size(48, 44),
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
    load();
  }

  Future<void> load() async {
    final found = await Future.wait([
      for (final f in guiaFoodsIn(widget.group))
        findTaco(widget.repository, f.taco),
    ]);
    if (!mounted) return;
    setState(() => options = [for (final f in found) ?f]);
  }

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
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            for (final food in options!) ...[
              Material(
                color: context.tf.surface,
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: Icon(
                    guiaGroupIcons[widget.group],
                    color: context.tf.primary,
                  ),
                  title: Text(
                    food.displayNameFor(locale),
                    style: const TextStyle(fontWeight: FontWeight.w600),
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
