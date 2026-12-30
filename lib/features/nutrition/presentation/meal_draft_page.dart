import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:trainforge/composition/app_dependency_scope.dart';
import 'package:trainforge/core/l10n/localized_context.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/shared/widgets/draft_guard.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';
import 'package:trainforge/shared/widgets/main_action.dart';
import 'package:trainforge/shared/widgets/scoped_route.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';
import '../../food_reference/domain/food_reference.dart';
import '../../food_reference/presentation/food_labels.dart';
import '../../food_reference/presentation/food_page.dart';
import '../data/offline_nutrition_repository.dart';
import '../domain/day_meals.dart';
import '../domain/exact_nutrition.dart';
import '../domain/guia_meals.dart';
import '../domain/meals.dart';
import '../domain/nutrition.dart';
import '../domain/usual_meals.dart';
import 'amount_sheet.dart';
import 'food_capture.dart';
import 'food_offline_labels.dart';
import 'food_thumb.dart';
import 'meal_controllers.dart';
import 'meals_today_page.dart' show mealKindOf;
import 'nutrition_feedback.dart';
import 'nutrition_forms.dart' show validateNutritionForm;
import 'own_food_picker_page.dart';
import 'swap_food_page.dart';

/// What opens as soon as the plate does: the way the person picked.
enum PlateStart { search, voice, photo }

/// Opens the plate of a meal. [kind] is the meal of the day ("lunch"), to
/// find what the person usually eats in it; [suggest] starts with an example
/// from the Guia already on the plate.
typedef OpenPlate =
    Future<void> Function({
      String? title,
      String? kind,
      PlateStart? start,
      bool suggest,
    });

/// The plate: one meal, whatever the way its foods got here (a suggestion, a
/// meal eaten before, search, voice, photo or code). On top, energy and
/// macronutrients added up from each food's source and the amount given. An
/// amount nobody gave stays "quanto?" and out of the total until the person
/// says it. Nothing reaches the diary before "Salvar".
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
  final String? kind;
  final PlateStart? start;
  final bool suggest;

  /// The catalog, for the Guia's foods; the app's own by default.
  final FoodRepository? foods;
  final DateTime Function() now;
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
    this.kind,
    this.start,
    this.suggest = false,
    this.foods,
    this.now = DateTime.now,
  });
  @override
  State<MealDraftPage> createState() => _MealDraftPageState();
}

/// The nutrients shown on the plate, in order.
const _macros = ['protein_g', 'carbohydrate_g', 'fat_g'];

class _MealDraftPageState extends State<MealDraftPage> {
  /// Days of diary read back for usual meals and last amounts (an app rule).
  static const lookBack = Duration(days: 60);

  late final MealDraftController controller;
  final guard = GlobalKey<DraftGuardState>();
  final title = TextEditingController();
  final form = GlobalKey<FormState>();

  /// Nutrients as the diary would save them, by food, version and amount: an
  /// answer for another amount can never show as this one's. Null: unknown.
  final nutrients = <String, List<Json>?>{};
  List<UsualMeal> usual = const [];
  Map<String, (String, String)> last = const {};
  late final List<GuiaMeal> ideas = guiaMealsFor(switch (kind) {
    'breakfast' || 'lunch' || 'dinner' => kind,
    _ => 'snack',
  });
  int idea = 0;
  bool filling = false, photoBusy = false, photoAvailable = false;
  FoodCapture? capture;
  FoodRepository? foods;
  int _fill = 0;

  String get kind => widget.kind ?? mealSlotAt(controller.when);

  @override
  void initState() {
    super.initState();
    controller = MealDraftController(
      repository: widget.repository,
      accountId: widget.accountId,
      currentAccountId: widget.currentAccountId,
      occurredAt: widget.initialWhen ?? widget.now(),
      title: widget.initialTitle ?? '',
    );
    title.text = controller.title;
    widget.sessionChanges.addListener(accountChanged);
    controller.addListener(refreshNutrients);
    final diary = widget.nutrition;
    if (diary is OfflineNutritionRepository) {
      final ways = capture = FoodCapture(repository: diary);
      ways.classifier.available().then((ok) {
        if (mounted && ok) setState(() => photoAvailable = true);
      }).ignore();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => begin());
  }

  Future<void> begin() async {
    if (!mounted) return;
    foods =
        widget.foods ??
        (widget.nutrition is OfflineNutritionRepository
            ? (widget.nutrition as OfflineNutritionRepository).catalog
            : context
                  .getInheritedWidgetOfExactType<AppDependencyScope>()
                  ?.dependencies
                  .createFoodRepository());
    switch (widget.start) {
      case PlateStart.search:
        add().ignore();
      case PlateStart.voice:
        voice().ignore();
      case PlateStart.photo:
        photo().ignore();
      case null:
    }
    await readHistory();
    if (mounted && widget.suggest && controller.items.isEmpty) {
      await showIdea(0);
    }
  }

  Future<void> readHistory() async {
    final diary = widget.nutrition;
    if (diary is! MealHistory) return;
    try {
      final meals = await (diary as MealHistory).mealsSince(
        widget.now().subtract(lookBack),
      );
      if (!mounted || !controller.active) return;
      setState(() {
        usual = usualMeals(
          meals,
          kind: kind,
          kindOf: (m) => mealKindOf(m.title) ?? mealSlotAt(m.at),
        );
        last = lastAmounts(meals);
      });
    } catch (_) {
      // Without the history the plate only starts empty.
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

  static String _amountKey(MealDraftItem item) {
    final i = item.input;
    return [i['foodId'], i['foodVersion'], i['quantity'], i['unit']].join('|');
  }

  /// Computes only the amounts not seen yet.
  void refreshNutrients() {
    final source = widget.nutrition;
    if (source is! NutritionPreview) return;
    for (final item in controller.items) {
      if (!item.ready) continue;
      final key = _amountKey(item);
      if (nutrients.containsKey(key)) continue;
      nutrients[key] = null;
      final input = item.input;
      (source as NutritionPreview)
          .previewNutrients(
            input['foodId'] as String,
            input['foodVersion'] as String,
            input['quantity'] as String,
            input['unit'] as String,
          )
          .then(
            (value) {
              if (mounted) setState(() => nutrients[key] = value);
            },
            // Tried again the next time this amount shows up.
            onError: (Object _) {
              nutrients.remove(key);
            },
          );
    }
  }

  // ---- Something ready ----

  /// The last amount of a food, when it still has the same unit.
  Json? lastInput(FoodReference food) {
    final amount = last[food.id];
    if (amount == null || amount.$2 != (food.basisUnit ?? 'g')) return null;
    final input = amountInput(food, quantity: amount.$1, when: controller.when);
    return validDecimal(amount.$1, positive: true) ? input : null;
  }

  Future<void> showIdea(int i) async {
    final catalog = foods;
    if (catalog == null || ideas.isEmpty || controller.locked) return;
    final g = ++_fill, before = controller.items;
    setState(() {
      idea = i % ideas.length;
      filling = true;
    });
    final found = await Future.wait([
      for (final f in ideas[idea].foods) findTaco(catalog, f.taco),
    ]);
    if (!mounted || g != _fill) return;
    setState(() => filling = false);
    if (!_unchanged(before)) return;
    replaceAll([
      for (final food in found)
        if (food != null) MealDraftItem(food, lastInput(food)),
    ]);
  }

  Future<void> repeat(UsualMeal meal) async {
    final diary = widget.nutrition;
    if (diary is! MealHistory || controller.locked) return;
    final g = ++_fill, before = controller.items;
    setState(() => filling = true);
    final items = <MealDraftItem>[];
    for (final e in meal.last.entries) {
      FoodReference? food;
      try {
        food = await (diary as MealHistory).knownFood(
          e['foodId'] as String,
          e['foodVersion'] as String,
        );
      } catch (_) {}
      if (food == null) continue;
      final quantity = '${e['quantity']}';
      items.add(
        MealDraftItem(
          food,
          e['unit'] == (food.basisUnit ?? 'g') &&
                  validDecimal(quantity, positive: true)
              ? amountInput(food, quantity: quantity, when: controller.when)
              : null,
        ),
      );
    }
    if (!mounted || g != _fill) return;
    setState(() => filling = false);
    if (_unchanged(before)) replaceAll(items);
  }

  /// The person did not touch the plate while a suggestion was being read.
  bool _unchanged(List<MealDraftItem> before) {
    final now = controller.items;
    return now.length == before.length &&
        [
          for (final (i, item) in now.indexed) identical(item, before[i]),
        ].every((same) => same);
  }

  /// Foods the person had put there come back with "Desfazer".
  void replaceAll(List<MealDraftItem> items) {
    if (items.isEmpty || !controller.active || controller.locked) return;
    final before = controller.items, mine = controller.dirty;
    controller.fill(items);
    if (!mine || before.isEmpty) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(shellLabel(context, 'plateReplaced')),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          persist: MediaQuery.accessibleNavigationOf(context),
          action: SnackBarAction(
            label: shellLabel(context, 'historyUndo'),
            onPressed: () => controller.fill(before, suggested: false),
          ),
        ),
      );
  }

  // ---- Foods one by one ----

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

  /// Asks the amount of a food that is not on the plate yet; false when the
  /// person gave none (the food stays out).
  Future<bool> addFood(FoodReference food) async {
    if (!controller.active || controller.locked) return false;
    final input = await askAmount(
      context,
      food: food,
      nutrition: widget.nutrition,
      when: controller.when,
      last: lastInput(food)?['quantity'] as String?,
    );
    if (!mounted ||
        !controller.active ||
        controller.locked ||
        input == null ||
        controller.items.length >= 32) {
      return false;
    }
    controller.add(food, input);
    return true;
  }

  Future<void> add() async {
    if (!controller.active || controller.locked) return;
    final food = await pickFood();
    if (mounted && food != null) await addFood(food);
  }

  Future<void> voice() async =>
      capture?.voice(context, record: (food) => addFood(food));

  Future<void> photo() async {
    if (photoBusy) return;
    final food = await capture?.photo(
      context,
      onBusy: (busy) => mounted ? setState(() => photoBusy = busy) : null,
    );
    if (mounted && food != null) await addFood(food);
  }

  Future<void> code() async {
    final food = await capture?.scan(context);
    if (mounted && food != null) await addFood(food);
  }

  /// The amount of item [index]; false when the sheet was closed.
  Future<bool> editAmount(int index) async {
    if (controller.locked) return false;
    final item = controller.items[index];
    final input = await askAmount(
      context,
      food: item.food,
      nutrition: widget.nutrition,
      when: controller.when,
      current: item.ready ? item.input : null,
      last: lastInput(item.food)?['quantity'] as String?,
    );
    if (!mounted || input == null || !identical(item, _itemAt(index))) {
      return false;
    }
    controller.replace(index, item.food, input);
    return true;
  }

  MealDraftItem? _itemAt(int i) =>
      i < controller.items.length ? controller.items[i] : null;

  /// The same amount stays on the new food when the unit is the same; a
  /// household measure belonged to the other food and becomes its grams.
  Future<void> swap(int index) async {
    if (controller.locked) return;
    final item = controller.items[index];
    final group = guiaGroupOf(item.food.name), catalog = foods;
    final FoodReference? food;
    if (group == null || catalog == null || widget.chooseFood != null) {
      food = await pickFood();
    } else {
      food = await pushWithProfile<FoodReference>(
        context,
        SwapFoodPage(
          group: group,
          current: item.food.name,
          repository: catalog,
          nutrition: widget.nutrition,
          amount: item.ready ? item.input : null,
        ),
      );
    }
    if (!mounted ||
        !controller.active ||
        food == null ||
        !identical(item, _itemAt(index))) {
      return;
    }
    controller.replace(
      index,
      food,
      item.ready ? sameAmount(food, item.input, controller.when) : null,
    );
  }

  void step(int index, int direction) {
    if (controller.locked) return;
    final item = controller.items[index];
    final next = steppedAmount(item.food, item.input, direction);
    if (next != null) controller.replace(index, item.food, next);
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

  /// The button is the confirmation. What still has no amount is asked now,
  /// one by one; closing a question keeps the whole plate as it is.
  Future<void> submit() async {
    if (!controller.uncertain) {
      if (!validateNutritionForm(form, context)) return;
      for (;;) {
        final index = controller.items.indexWhere((i) => !i.ready);
        if (index < 0) break;
        if (!await editAmount(index)) return;
      }
      if (!mounted || !controller.active) return;
      controller.setReviewed(true);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await controller.submit();
    if (mounted && controller.active && controller.confirmed != null) {
      guard.currentState!.complete(controller.confirmed);
    }
  }

  /// Sum of one nutrient over what has an amount; null when an item lacks it
  /// in its source or is still being computed.
  ({double? value, int missing}) total(String id, String unit) {
    final ready = [
      for (final i in controller.items)
        if (i.ready) i,
    ];
    final values = [for (final i in ready) nutrients[_amountKey(i)]];
    if (values.isEmpty || values.any((v) => v == null)) {
      return (value: null, missing: 0);
    }
    final totals = exactTotals([
      for (final v in values)
        {
          'calculation': {'nutrients': v},
        },
    ]);
    final group = objects(
      totals['nutrients'],
    ).where((n) => n['nutrientId'] == id && n['unit'] == unit);
    if (group.isEmpty) return (value: null, missing: ready.length);
    final g = group.first;
    final missing = g['unknownEntries'] as int;
    return (
      value: missing == 0 && g['value'] != null
          ? double.tryParse(g['value'] as String)
          : null,
      missing: missing,
    );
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
        body: Form(
          key: form,
          child: Column(
            children: [
              Expanded(child: _plate(context)),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  12 + MediaQuery.paddingOf(context).bottom,
                ),
                child: _save(context),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _save(BuildContext context) {
    if (controller.conflict) {
      return OutlinedButton(
        onPressed: () => guard.currentState!.complete(null),
        child: Text(context.l10n.leaveCheckHistory),
      );
    }
    final name = widget.initialTitle;
    return MainAction(
      label: controller.busy
          ? context.l10n.confirming
          : controller.uncertain
          ? context.l10n.retryConfirmation
          : name == null
          ? shellLabel(context, 'plateSaveAny')
          : shellLabel(
              context,
              'plateSave',
            ).replaceAll('{m}', name.toLowerCase()),
      icon: Icons.check,
      onPressed: controller.busy || controller.items.isEmpty ? null : submit,
    );
  }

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
    final pending = items.where((i) => !i.ready).length;
    final heading = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w800,
      color: context.tf.ink,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      children: [
        Text(
          slot,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: controller.locked ? null : pickTime,
            icon: const Icon(Icons.schedule, size: 18),
            label: Text(
              '${context.displayDate(controller.when)} · ${context.displayTime(controller.when)}',
            ),
          ),
        ),
        const SizedBox(height: 6),
        _Total(
          kcal: kcal.value,
          items: items.length,
          macros: {for (final id in _macros) id: total(id, 'g').value},
          note: pending > 0
              ? l('platePending').replaceAll('{n}', '$pending')
              : missing > 0
              ? l('plateMissing').replaceAll('{n}', '$missing')
              : l('plateSourceNote'),
          number: number,
        ),
        const SizedBox(height: 14),
        if (!controller.locked &&
            !controller.dirty &&
            (usual.isNotEmpty || foods != null && ideas.isNotEmpty)) ...[
          Text(l('plateStart'), style: heading),
          const SizedBox(height: 8),
          for (final meal in usual) ...[
            _Ready(
              foods: [
                for (final e in meal.last.entries)
                  (
                    '${object(object(e['calculation'])['food'])['nameOriginal'] ?? ''}',
                    entryDisplayName(e, foodContentLocale(context)),
                  ),
              ],
              hint: [
                if (meal.times > 1)
                  l('plateUsualTimes').replaceAll('{n}', '${meal.times}'),
                l(
                  'plateUsualLast',
                ).replaceAll('{d}', _day(context, meal.last.at)),
                if (meal.last.kcal != null)
                  '${number.format(meal.last.kcal!.round())} kcal',
              ].join(' · '),
              onTap: filling ? null : () => repeat(meal),
            ),
            const SizedBox(height: 8),
          ],
          if (foods != null && ideas.isNotEmpty)
            _Ready(
              icon: Icons.menu_book_outlined,
              foods: [('', ideas[idea].caption)],
              hint:
                  '${l('planFromGuia')} · ${idea + 1}/${ideas.length}'
                  '${ideas[idea].missing.isEmpty ? '' : ' · ${l('planMissing').replaceAll('{f}', ideas[idea].missing.join(', '))}'}',
              onTap: filling ? null : () => showIdea(idea),
              onNext: filling || ideas.length < 2
                  ? null
                  : () => showIdea(idea + 1),
            ),
          const SizedBox(height: 14),
        ],
        if (items.isEmpty && !filling)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              context.l10n.mealNoItems,
              style: TextStyle(color: context.tf.muted),
            ),
          ),
        for (final (i, item) in items.indexed) ...[
          _PlateRow(
            item: item,
            kcal: item.ready
                ? nutrientsKcal(nutrients[_amountKey(item)])
                : null,
            locked: controller.locked,
            onAmount: () => editAmount(i),
            onLess: () => step(i, -1),
            onMore: () => step(i, 1),
            onSwap: () => swap(i),
            onRemove: () => controller.remove(i),
          ),
          const SizedBox(height: 8),
        ],
        if (items.length >= 32)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(context.l10n.mealDraftLimit),
          )
        else ...[
          const SizedBox(height: 6),
          Text(l('plateAddMore'), style: heading),
          const SizedBox(height: 8),
          Row(
            spacing: 8,
            children: [
              for (final (icon, label, onTap) in [
                (Icons.search, l('foodSearch'), add),
                if (capture != null) ...[
                  (Icons.mic_none, l('foodTalk'), voice),
                  if (photoAvailable)
                    (Icons.photo_camera_outlined, l('foodPhoto'), photo),
                  (Icons.barcode_reader, l('plateCode'), code),
                ],
              ])
                Expanded(
                  child: _Way(
                    icon: icon,
                    label: label,
                    onTap: controller.locked ? null : onTap,
                  ),
                ),
            ],
          ),
          if (photoBusy)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(foodOfflineLabel(context, 'photoBusy')),
            ),
        ],
        if (widget.initialTitle == null) ...[
          const SizedBox(height: 14),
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
        ],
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
      ],
    );
  }

  String _day(BuildContext context, DateTime at) {
    final days = DateUtils.dateOnly(
      widget.now(),
    ).difference(DateUtils.dateOnly(at)).inDays;
    if (days <= 0) return shellLabel(context, 'plateToday');
    if (days == 1) return shellLabel(context, 'plateYesterday');
    final tag = Localizations.localeOf(context).toLanguageTag();
    return days < 7
        ? DateFormat.EEEE(tag).format(at)
        : DateFormat.MMMd(tag).format(at);
  }
}

class _Total extends StatelessWidget {
  final double? kcal;
  final int items;
  final Map<String, double?> macros;
  final String note;
  final NumberFormat number;
  const _Total({
    required this.kcal,
    required this.items,
    required this.macros,
    required this.note,
    required this.number,
  });
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final on = context.tf.onPrimary;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: ShapeDecoration(
        color: context.tf.primary,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(end: kcal ?? 0),
                duration: MediaQuery.maybeDisableAnimationsOf(context) ?? false
                    ? Duration.zero
                    : const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => Text(
                  kcal == null ? '—' : number.format(v.round()),
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: on,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Text(l('plateKcal'), style: TextStyle(fontSize: 13, color: on)),
              Text(
                '· ${l(items == 1 ? 'plateItemsOne' : 'plateItems').replaceAll('{n}', '$items')}',
                style: TextStyle(fontSize: 13, color: on),
              ),
            ],
          ),
          Row(
            spacing: 8,
            children: [
              for (final MapEntry(:key, :value) in macros.entries)
                Expanded(
                  child: _Macro(value: value, label: l('plate_$key')),
                ),
            ],
          ),
          Text(note, style: TextStyle(fontSize: 11.5, color: on)),
        ],
      ),
    );
  }
}

class _Macro extends StatelessWidget {
  final double? value;
  final String label;
  const _Macro({required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
    decoration: ShapeDecoration(
      color: context.tf.surface,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(14)),
    ),
    child: Column(
      children: [
        FittedBox(
          child: Text(
            value == null
                ? '—'
                : '${NumberFormat('0.#', Localizations.localeOf(context).toLanguageTag()).format(value)} g',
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

/// A meal ready to go on the plate with one tap.
class _Ready extends StatelessWidget {
  /// TACO name (for the photo) and name shown.
  final List<(String, String)> foods;
  final String hint;
  final IconData? icon;
  final VoidCallback? onTap, onNext;
  const _Ready({
    required this.foods,
    required this.hint,
    required this.onTap,
    this.icon,
    this.onNext,
  });
  @override
  Widget build(BuildContext context) => Material(
    color: context.tf.surface,
    shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(18)),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        child: Row(
          spacing: 10,
          children: [
            if (icon != null)
              Icon(icon, color: context.tf.primary)
            else
              FoodThumb(
                tacoName: foods.first.$1,
                icon: Icons.restaurant,
                size: 44,
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    icon == null
                        ? foods.map((f) => f.$2.split(',').first).join(', ')
                        : foods.single.$2,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    hint,
                    style: TextStyle(fontSize: 12, color: context.tf.muted),
                  ),
                ],
              ),
            ),
            if (onNext != null)
              IconButton(
                tooltip: shellLabel(context, 'planNext'),
                onPressed: onNext,
                icon: Icon(Icons.autorenew, color: context.tf.primary),
              ),
          ],
        ),
      ),
    ),
  );
}

class _Way extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _Way({required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: context.tf.surface,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(
            spacing: 4,
            children: [
              Icon(icon, color: context.tf.primary),
              FittedBox(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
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
  );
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

/// One food of the plate: tap the amount to type it; − and + for small
/// changes; "Trocar" for another food.
class _PlateRow extends StatelessWidget {
  final MealDraftItem item;
  final double? kcal;
  final bool locked;
  final VoidCallback onAmount, onLess, onMore, onSwap, onRemove;
  const _PlateRow({
    required this.item,
    required this.kcal,
    required this.locked,
    required this.onAmount,
    required this.onLess,
    required this.onMore,
    required this.onSwap,
    required this.onRemove,
  });
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final name = item.food.localizedName(context);
    var measure = l('plateHowMuch'), detail = '';
    if (item.ready) {
      final input = item.input, portion = input['portion'];
      measure =
          '${context.displayDecimal(input['quantity'] as String)} ${input['unit']}';
      detail = [
        if (portion is Map)
          '${context.displayDecimal(portion['count'] as String)} × ${portion['label']}',
        kcal == null
            ? l('plateNoKcal')
            : '${NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag()).format(kcal!.round())} kcal',
        item.food.sourceId == 'AL-TACO' ? 'TACO' : item.food.source.name,
      ].join(' · ');
    }
    Widget round(IconData icon, String tip, VoidCallback onTap) => IconButton(
      tooltip: tip,
      onPressed: locked ? null : onTap,
      color: context.tf.primary,
      icon: Icon(icon),
    );
    return Material(
      color: context.tf.surface,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FoodThumb(
                  tacoName: item.food.name,
                  sourceId: item.food.sourceId,
                  icon: Icons.restaurant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      if (detail.isNotEmpty)
                        Text(
                          detail,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: context.tf.muted,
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
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (item.ready) round(Icons.remove, l('plateLess'), onLess),
                    Semantics(
                      button: true,
                      label:
                          '${l('plateEditAmount').replaceAll('{f}', name)}, $measure',
                      excludeSemantics: true,
                      onTap: locked ? null : onAmount,
                      child: TextButton(
                        onPressed: locked ? null : onAmount,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(64, 48),
                          foregroundColor: item.ready
                              ? context.tf.ink
                              : context.tf.warningInk,
                        ),
                        child: Text(
                          measure,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    if (item.ready) round(Icons.add, l('plateMore'), onMore),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: OutlinedButton(
                    onPressed: locked ? null : onSwap,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: context.tf.primary, width: 1.5),
                    ),
                    child: Text(l('plateSwap')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
