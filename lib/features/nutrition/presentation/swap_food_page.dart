import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:trainforge/core/l10n/localized_context.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/food_reference/domain/food_reference.dart';
import 'package:trainforge/features/food_reference/presentation/food_labels.dart';
import 'package:trainforge/features/food_reference/presentation/food_page.dart';
import 'package:trainforge/features/nutrition/domain/eating_style.dart';
import 'package:trainforge/features/nutrition/domain/guia_meals.dart';
import 'package:trainforge/features/nutrition/domain/nutrition.dart';
import 'package:trainforge/features/nutrition/domain/regional_foods.dart';
import 'package:trainforge/features/nutrition/presentation/amount_sheet.dart';
import 'package:trainforge/features/nutrition/presentation/eating_style_cards.dart';
import 'package:trainforge/features/nutrition/presentation/food_thumb.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';
import 'package:trainforge/shared/widgets/info_note.dart';
import 'package:trainforge/shared/widgets/main_action.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';
import 'package:trainforge/shared/widgets/skeleton.dart';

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

/// The Guia group of a TACO food the app knows, or null (searched foods).
GuiaGroup? guiaGroupOf(String taco) {
  for (final group in GuiaGroup.values) {
    if (guiaFoodsIn(group).any((f) => f.taco == taco) ||
        homeFoodsIn(brRegions.toSet(), group).any((f) => f.taco == taco)) {
      return group;
    }
  }
  return null;
}

/// The amount of [input] on another [food], as grams or ml; null when the
/// unit is not the same (the person says it again).
Json? sameAmount(FoodReference food, Json input, DateTime when) {
  final quantity = input['quantity'] as String;
  return input['unit'] == (food.basisUnit ?? 'g') &&
          validDecimal(quantity, positive: true)
      ? amountInput(food, quantity: quantity, when: when)
      : null;
}

const _icons = {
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

/// "Trocar": other foods of the same Guia group, with the energy of the same
/// amount, and the whole catalog. "Confirmar" takes the marked one.
class SwapFoodPage extends StatefulWidget {
  final GuiaGroup group;
  final String current;
  final FoodRepository repository;
  final NutritionRepository? nutrition;

  /// The amount on the plate, when the person already gave one.
  final Json? amount;
  const SwapFoodPage({
    super.key,
    required this.group,
    required this.current,
    required this.repository,
    this.nutrition,
    this.amount,
  });

  @override
  State<SwapFoodPage> createState() => _SwapFoodPageState();
}

class _SwapFoodPageState extends State<SwapFoodPage> {
  List<FoodReference>? options;
  FoodReference? chosen;
  Set<String> home = const {};

  /// kcal of the same amount, by food id.
  final kcal = <String, double>{};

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
    final seen = <String>{widget.current};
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
    await readKcal();
  }

  Future<void> readKcal() async {
    final amount = widget.amount, source = widget.nutrition;
    if (amount == null || source is! NutritionPreview) return;
    for (final food in options ?? const <FoodReference>[]) {
      if (amount['unit'] != (food.basisUnit ?? 'g')) continue;
      try {
        final value = nutrientsKcal(
          await (source as NutritionPreview).previewNutrients(
            food.id,
            food.versionId,
            amount['quantity'] as String,
            amount['unit'] as String,
          ),
        );
        if (value != null) kcal[food.id] = value;
      } catch (_) {}
    }
    if (mounted) setState(() {});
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
    final amount = widget.amount;
    final number = NumberFormat.decimalPattern(context.l10n.localeName);
    final quantity = amount == null
        ? null
        : '${context.displayDecimal(amount['quantity'] as String)} ${amount['unit']}';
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
                  l('planSwapTitle'),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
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
                        spacing: 10,
                        children: [
                          Icon(Icons.search, color: context.tf.primary),
                          Expanded(
                            child: Text(
                              l('planSearchAll'),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: context.tf.primary,
                              ),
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
                        side: chosen?.id == food.id
                            ? BorderSide(color: context.tf.primary, width: 2)
                            : BorderSide.none,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        selected: chosen?.id == food.id,
                        selectedColor: context.tf.ink,
                        leading: FoodThumb(
                          tacoName: food.name,
                          sourceId: food.sourceId,
                          icon: _icons[widget.group]!,
                          size: 44,
                        ),
                        title: Text(
                          food.displayNameFor(locale),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Wrap(
                          spacing: 6,
                          children: [
                            if (kcal[food.id] != null)
                              Text(
                                '$quantity · ${number.format(kcal[food.id]!.round())} kcal',
                                style: TextStyle(color: context.tf.muted),
                              ),
                            if (isHomeFood(home, food.name))
                              HomeFoodChip(label: l('homeFoodChip')),
                            FitChip(
                              taco: food.name,
                              known: food.sourceId == 'AL-TACO',
                            ),
                          ],
                        ),
                        trailing: Icon(
                          chosen?.id == food.id
                              ? Icons.check_circle
                              : Icons.add_circle_outline,
                          color: chosen?.id == food.id
                              ? context.tf.primary
                              : context.tf.muted,
                        ),
                        onTap: () => setState(() => chosen = food),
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
              12 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                if (quantity != null)
                  Text(
                    l('planSameAmount').replaceAll('{q}', quantity),
                    style: TextStyle(fontSize: 12.5, color: context.tf.muted),
                  ),
                MainAction(
                  label: l('planConfirm'),
                  icon: Icons.check,
                  onPressed: chosen == null
                      ? null
                      : () => Navigator.pop(context, chosen),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
