import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:trainforge/core/l10n/localized_context.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/shared/widgets/draft_guard.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';
import 'package:trainforge/shared/widgets/main_action.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';
import '../../food_reference/domain/food_reference.dart';
import '../../food_reference/presentation/food_labels.dart';
import '../../food_reference/presentation/food_page.dart';
import '../domain/day_meals.dart';
import '../domain/exact_nutrition.dart';
import '../domain/meals.dart';
import '../domain/nutrition.dart';
import '../domain/portion_quantity.dart';
import 'meal_controllers.dart';
import 'nutrition_feedback.dart';
import 'nutrition_forms.dart';
import 'own_food_picker_page.dart';

/// "Monte o prato": the meal being recorded as a plate. On top, energy and
/// macronutrients added up from each food's source and the quantity given;
/// each item has - and + for its portion, "Trocar" and remove. Nothing is
/// estimated by the app: a value the source lacks leaves the total blank.
class MealDraftPage extends StatefulWidget {
  final MealRepository repository;
  final NutritionRepository nutrition;
  final String accountId;
  final String? Function() currentAccountId;
  final Listenable sessionChanges;
  final Future<FoodReference?> Function(BuildContext)? chooseFood;
  final DateTime? initialWhen;

  /// The meal's name when it was picked before (e.g. "Almoço").
  final String? initialTitle;

  /// Foods to start with (a meal plan): each one asks for its amount.
  final List<FoodReference> initialFoods;

  /// The last amount recorded for a food (by food id), to start its form.
  final Map<String, String> initialQuantities;
  const MealDraftPage({
    super.key,
    required this.repository,
    required this.nutrition,
    required this.accountId,
    required this.currentAccountId,
    required this.sessionChanges,
    this.chooseFood,
    this.initialWhen,
    this.initialTitle,
    this.initialFoods = const [],
    this.initialQuantities = const {},
  });
  @override
  State<MealDraftPage> createState() => _MealDraftPageState();
}

/// The nutrients shown on the plate, in order.
const _macros = ['protein_g', 'carbohydrate_g', 'fat_g'];

class _MealDraftPageState extends State<MealDraftPage> {
  late final MealDraftController controller;
  final guard = GlobalKey<DraftGuardState>();
  final title = TextEditingController();
  final form = GlobalKey<FormState>();

  /// Nutrients of each item as the diary would save them; null while being
  /// read or when the repository cannot preview.
  List<List<Json>?> previews = [];
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    controller = MealDraftController(
      repository: widget.repository,
      accountId: widget.accountId,
      currentAccountId: widget.currentAccountId,
      occurredAt: widget.initialWhen ?? DateTime.now(),
      title: widget.initialTitle ?? '',
    );
    title.text = controller.title;
    widget.sessionChanges.addListener(accountChanged);
    if (widget.initialFoods.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => addPlanned());
    }
  }

  void accountChanged() {
    controller.accountChanged();
    if (!controller.active) {
      title.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      });
    }
  }

  @override
  void dispose() {
    widget.sessionChanges.removeListener(accountChanged);
    controller.dispose();
    title.dispose();
    super.dispose();
  }

  /// Reads the nutrients of every item again (after any change).
  Future<void> refreshPreviews() async {
    final source = widget.nutrition;
    final items = controller.items;
    final g = ++_generation;
    if (source is! NutritionPreview) {
      setState(() => previews = List.filled(items.length, null));
      return;
    }
    final preview = source as NutritionPreview;
    final values = await Future.wait([
      for (final item in items)
        preview
            .previewNutrients(
              item.input['foodId'] as String,
              item.input['foodVersion'] as String,
              item.input['quantity'] as String,
              item.input['unit'] as String,
            )
            .then<List<Json>?>((v) => v)
            .catchError((_) => null),
    ]);
    if (mounted && g == _generation) setState(() => previews = values);
  }

  /// Catalog or own foods, then the food itself.
  Future<FoodReference?> pickFood() async {
    if (widget.chooseFood != null) return widget.chooseFood!(context);
    String l(String k) => shellLabel(context, k);
    final own = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => SingleChildScrollView(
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
              context.l10n.chooseMealFoodSource,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            _SourceCard(
              icon: Icons.search,
              title: context.l10n.mealLibraryFood,
              hint: l('plateCatalogHint'),
              onTap: () => Navigator.pop(context, false),
            ),
            _SourceCard(
              icon: Icons.bookmark_outline,
              title: context.l10n.mealOwnFoods,
              hint: l('plateOwnHint'),
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
    if (!mounted || !controller.active || own == null) return null;
    return Navigator.push<FoodReference>(
      context,
      MaterialPageRoute(
        builder: (_) => own
            ? OwnFoodPickerPage(
                repository: widget.nutrition,
                accountId: widget.accountId,
                currentAccountId: widget.currentAccountId,
                sessionChanges: widget.sessionChanges,
              )
            : const FoodPage(selectForConsumption: true),
      ),
    );
  }

  /// The quantity form of the food (portions from its source or grams).
  Future<Json?> prepare(FoodReference food, {String? quantity}) =>
      Navigator.push<Json>(
        context,
        MaterialPageRoute(
          builder: (_) => EntryFormPage(
            food: food,
            repository: widget.nutrition,
            prepareForMeal: true,
            initialWhen: controller.when,
            initialQuantity: quantity,
          ),
        ),
      );

  /// The plan's foods, one amount form after another; a closed form skips
  /// that food (the Guia gives no amount, so none is assumed).
  Future<void> addPlanned() async {
    for (final food in widget.initialFoods) {
      if (!mounted || !controller.active || controller.items.length >= 32) {
        return;
      }
      final input = await prepare(
        food,
        quantity: widget.initialQuantities[food.id],
      );
      if (!mounted || !controller.active || input == null) continue;
      controller.add(food, input);
    }
    if (mounted) await refreshPreviews();
  }

  Future<void> add() async {
    if (!controller.active ||
        controller.locked ||
        controller.items.length >= 32) {
      return;
    }
    final food = await pickFood();
    if (!mounted || !controller.active || food == null) return;
    final input = await prepare(food);
    if (!mounted || !controller.active || input == null) return;
    controller.add(food, input);
    await refreshPreviews();
  }

  Future<void> swap(int index) async {
    if (controller.locked) return;
    final food = await pickFood();
    if (!mounted || !controller.active || food == null) return;
    final input = await prepare(food);
    if (!mounted || !controller.active || input == null) return;
    controller.replace(index, food, input);
    await refreshPreviews();
  }

  void remove(int index) {
    controller.remove(index);
    refreshPreviews();
  }

  /// - and +: half a portion of the source's household measure, or 10 g/ml
  /// without one. Quantities stay exact decimals.
  void step(int index, int direction) {
    if (controller.locked) return;
    final item = controller.items[index];
    final input = item.input;
    final raw = input['portion'];
    if (raw is Map) {
      final portion = item.food.portions.where((p) => p.id == raw['id']);
      if (portion.length != 1) return;
      final count = ExactAmount.parse(raw['count'] as String);
      final next =
          count + ExactAmount(BigInt.from(direction), BigInt.two); // ± 0.5
      if (next.numerator <= BigInt.zero) return;
      final text = next.exactDecimal();
      final quantity = derivedPortionQuantity(portion.single, text);
      if (quantity == null) return;
      input['quantity'] = quantity;
      input['portion'] = {...raw, 'count': text};
    } else {
      final q = ExactAmount.parse(input['quantity'] as String);
      final next = q + ExactAmount(BigInt.from(10 * direction), BigInt.one);
      if (next.numerator <= BigInt.zero) return;
      final text = next.exactDecimal();
      if (!validDecimal(text, positive: true)) return;
      input['quantity'] = text;
    }
    controller.replace(index, item.food, input);
    refreshPreviews();
  }

  Future<void> pickTime() async {
    if (controller.locked) return;
    final when = controller.when;
    final day = await showDatePicker(
      context: context,
      initialDate: when,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
    );
    if (day == null || !mounted || !controller.active) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(when),
    );
    if (time != null && mounted && controller.active) {
      controller.setWhen(
        DateTime(day.year, day.month, day.day, time.hour, time.minute),
      );
    }
  }

  Future<void> submit() async {
    if (!controller.uncertain && !validateNutritionForm(form, context)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await controller.submit();
    if (mounted && controller.active && controller.confirmed != null) {
      guard.currentState!.complete(controller.confirmed);
    }
  }

  /// Sum of one nutrient over the plate; null when an item lacks it in its
  /// source or is still being read.
  ({double? value, int missing}) total(String id, String unit) {
    final items = controller.items;
    if (items.isEmpty || previews.length != items.length) {
      return (value: null, missing: 0);
    }
    if (previews.any((p) => p == null)) return (value: null, missing: 0);
    final totals = exactTotals([
      for (final p in previews)
        {
          'calculation': {'nutrients': p},
        },
    ]);
    final group = objects(
      totals['nutrients'],
    ).where((n) => n['nutrientId'] == id && n['unit'] == unit);
    if (group.isEmpty) return (value: null, missing: items.length);
    final g = group.first;
    final missing = g['unknownEntries'] as int;
    return (
      value: missing == 0 && g['value'] != null
          ? double.tryParse(g['value'] as String)
          : null,
      missing: missing,
    );
  }

  double? itemKcal(int index) {
    if (index >= previews.length) return null;
    final p = previews[index];
    if (p == null) return null;
    for (final n in p) {
      if (n['nutrientId'] == 'energy_kcal' &&
          n['unit'] == 'kcal' &&
          n['value'] != null) {
        return double.tryParse(n['value'] as String);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => DraftGuard(
      key: guard,
      dirty: controller.dirty,
      busy: controller.busy,
      uncertain: controller.uncertain,
      uncertainMessage: controller.conflict
          ? context.l10n.mealConflictNotice
          : null,
      child: FigmaRouteFrame(
        body: Form(key: form, child: _plate(context)),
      ),
    ),
  );

  Widget _plate(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final items = controller.items;
    // The picked meal keeps its name, whatever the time ("Almoço" at 16:00).
    final slot =
        widget.initialTitle ?? l('meal_${mealSlotAt(controller.when)}');
    final kcal = total('energy_kcal', 'kcal');
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final missing = [
      kcal.missing,
      for (final id in _macros) total(id, 'g').missing,
    ].reduce((a, b) => a > b ? a : b);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        28 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Text(
          slot,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: controller.locked ? null : pickTime,
            icon: const Icon(Icons.schedule, size: 18),
            label: Text(
              context.displayTimestamp(controller.when.toIso8601String()),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: kcal.value ?? 0),
                    duration:
                        MediaQuery.maybeDisableAnimationsOf(context) ?? false
                        ? Duration.zero
                        : const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Text(
                      kcal.value == null ? '—' : number.format(v.round()),
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Text(
                    l('plateKcal'),
                    style: TextStyle(fontSize: 13, color: context.tf.muted),
                  ),
                  _Pill(
                    l(
                      items.length == 1 ? 'plateItemsOne' : 'plateItems',
                    ).replaceAll('{n}', '${items.length}'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                spacing: 8,
                children: [
                  for (final id in _macros)
                    Expanded(
                      child: _Macro(
                        value: total(id, 'g').value,
                        label: l('plate_$id'),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                missing > 0
                    ? l('plateMissing').replaceAll('{n}', '$missing')
                    : l('plateSourceNote'),
                style: TextStyle(fontSize: 11.5, color: context.tf.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Panel(
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    context.l10n.mealNoItems,
                    style: TextStyle(color: context.tf.muted),
                  ),
                ),
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) Divider(height: 1, color: context.tf.soft),
                _PlateRow(
                  item: items[i],
                  kcal: itemKcal(i),
                  locked: controller.locked,
                  onLess: () => step(i, -1),
                  onMore: () => step(i, 1),
                  onSwap: () => swap(i),
                  onRemove: () => remove(i),
                ),
              ],
              if (items.length >= 32)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(context.l10n.mealDraftLimit),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: controller.locked || items.length >= 32
                      ? null
                      : add,
                  icon: const Icon(Icons.add),
                  label: Text(context.l10n.addMealItem),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: title,
          enabled: !controller.locked,
          maxLength: 80,
          decoration: InputDecoration(
            labelText: context.l10n.mealTitle,
            hintText: slot,
          ),
          onChanged: controller.setTitle,
          validator: (value) => value != null && value.runes.length <= 80
              ? null
              : context.l10n.nutritionCheckFields,
        ),
        CheckboxListTile(
          value: controller.reviewed,
          onChanged: controller.locked
              ? null
              : (value) => controller.setReviewed(value ?? false),
          title: Text(context.l10n.mealReviewConfirmation),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        if (controller.error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              controller.conflict
                  ? context.l10n.mealConflictNotice
                  : localizedNutritionFeedback(context, controller.error!),
            ),
          ),
        if (controller.uncertain && !controller.conflict)
          Text(context.l10n.intakeUncertain),
        const SizedBox(height: 8),
        if (controller.conflict)
          OutlinedButton(
            onPressed: () => guard.currentState!.complete(null),
            child: Text(context.l10n.leaveCheckHistory),
          )
        else
          MainAction(
            label: controller.busy
                ? context.l10n.confirming
                : controller.uncertain
                ? context.l10n.retryConfirmation
                : context.l10n.confirmMeal,
            icon: Icons.check,
            onPressed:
                controller.busy ||
                    (!controller.uncertain &&
                        (!controller.reviewed || items.isEmpty))
                ? null
                : submit,
          ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const _Panel({required this.child, this.padding = const EdgeInsets.all(16)});
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: ShapeDecoration(
      color: context.tf.surface,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(24)),
    ),
    child: child,
  );
}

class _Pill extends StatelessWidget {
  final String text;
  const _Pill(this.text);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: context.tf.soft,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: context.tf.primary,
      ),
    ),
  );
}

class _Macro extends StatelessWidget {
  final double? value;
  final String label;
  const _Macro({required this.value, required this.label});
  @override
  Widget build(BuildContext context) {
    final text = value == null
        ? '—'
        : '${NumberFormat('0.#', Localizations.localeOf(context).toLanguageTag()).format(value)} g';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: ShapeDecoration(
        color: context.tf.soft,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      child: Column(
        children: [
          FittedBox(
            child: Text(
              text,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ),
          FittedBox(
            child: Text(
              label,
              style: TextStyle(fontSize: 11, color: context.tf.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceCard extends StatelessWidget {
  final IconData icon;
  final String title, hint;
  final VoidCallback onTap;
  const _SourceCard({
    required this.icon,
    required this.title,
    required this.hint,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Material(
    color: context.tf.surface,
    shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(20)),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: ShapeDecoration(
                color: context.tf.soft,
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Icon(icon, color: context.tf.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    hint,
                    style: TextStyle(fontSize: 12, color: context.tf.muted),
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

class _PlateRow extends StatelessWidget {
  final MealDraftItem item;
  final double? kcal;
  final bool locked;
  final VoidCallback onLess, onMore, onSwap, onRemove;
  const _PlateRow({
    required this.item,
    required this.kcal,
    required this.locked,
    required this.onLess,
    required this.onMore,
    required this.onSwap,
    required this.onRemove,
  });
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final input = item.input;
    final portion = input['portion'];
    final amount =
        '${context.displayDecimal(input['quantity'] as String)} ${input['unit']}';
    final measure = portion is Map
        ? '${context.displayDecimal(portion['count'] as String)} × ${portion['label']} ($amount)'
        : amount;
    final kcalText = kcal == null
        ? l('plateNoKcal')
        : '${NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag()).format(kcal!.round())} kcal';
    Widget round(IconData icon, String tip, VoidCallback onTap) =>
        SizedBox.square(
          dimension: 36,
          child: IconButton.filledTonal(
            tooltip: tip,
            padding: EdgeInsets.zero,
            iconSize: 18,
            onPressed: locked ? null : onTap,
            icon: Icon(icon),
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.food.localizedName(context),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      measure,
                      style: TextStyle(fontSize: 12.5, color: context.tf.muted),
                    ),
                    Text(
                      '${item.food.source.name} · $kcalText',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: context.tf.primary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.l10n.removeMealItem,
                onPressed: locked ? null : onRemove,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              round(Icons.remove, l('plateLess'), onLess),
              round(Icons.add, l('plateMore'), onMore),
              TextButton.icon(
                onPressed: locked ? null : onSwap,
                icon: const Icon(Icons.swap_horiz, size: 18),
                label: Text(l('plateSwap')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
