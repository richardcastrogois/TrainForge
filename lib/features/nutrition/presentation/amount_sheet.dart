import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:trainforge/core/l10n/localized_context.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/food_reference/domain/food_reference.dart';
import 'package:trainforge/features/food_reference/presentation/food_labels.dart';
import 'package:trainforge/shared/widgets/main_action.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';

import '../domain/exact_nutrition.dart';
import '../domain/nutrition.dart';
import '../domain/portion_quantity.dart';
import 'food_thumb.dart';

/// Energy of a computed list of nutrients, or null without an exact value.
double? nutrientsKcal(List<Json>? nutrients) {
  for (final n in nutrients ?? const <Json>[]) {
    if (n['nutrientId'] == 'energy_kcal' &&
        n['unit'] == 'kcal' &&
        n['value'] != null) {
      return double.tryParse(n['value'] as String);
    }
  }
  return null;
}

/// "150 g" as the plate keeps it. [portion] is one of the food's own measures.
Json amountInput(
  FoodReference food, {
  required String quantity,
  required DateTime when,
  bool weighed = false,
  Json? portion,
  String preparation = '',
}) => {
  'foodId': food.id,
  'foodVersion': food.versionId,
  'quantity': quantity,
  'unit': food.basisUnit ?? 'g',
  'preparation': preparation,
  'occurredAt': when.toUtc().toIso8601String(),
  'timezone': offsetZone(when),
  'quantityEvidence': weighed ? 'measured' : 'estimated',
  'portion': ?portion,
  'revision': 0,
};

/// The next amount of a − / + tap: half a household measure, or 10 g/ml.
/// Null when it would reach zero. Exact decimals, never rounded.
Json? steppedAmount(FoodReference food, Json input, int direction) {
  final raw = input['portion'];
  if (raw is Map) {
    final portion = food.portions.where((p) => p.id == raw['id']);
    if (portion.length != 1) return null;
    final next =
        ExactAmount.parse(raw['count'] as String) +
        ExactAmount(BigInt.from(direction), BigInt.two);
    if (next.numerator <= BigInt.zero) return null;
    final count = next.exactDecimal();
    final quantity = derivedPortionQuantity(portion.single, count);
    if (quantity == null) return null;
    return {
      ...input,
      'quantity': quantity,
      'portion': {...raw, 'count': count},
    };
  }
  final next =
      ExactAmount.parse(input['quantity'] as String) +
      ExactAmount(BigInt.from(10 * direction), BigInt.one);
  if (next.numerator <= BigInt.zero) return null;
  final text = next.exactDecimal();
  return validDecimal(text, positive: true)
      ? {...input, 'quantity': text}
      : null;
}

/// "Quanto você comeu?": grams typed or a household measure of the source,
/// with the energy of that amount as it changes. Returns the item for the
/// plate, or null when closed. Nothing is filled in without a past record.
Future<Json?> askAmount(
  BuildContext context, {
  required FoodReference food,
  required NutritionRepository nutrition,
  required DateTime when,
  Json? current,
  String? last,
}) => showModalBottomSheet<Json>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => _AmountSheet(
    food: food,
    nutrition: nutrition,
    when: when,
    current: current,
    last: last,
  ),
);

class _AmountSheet extends StatefulWidget {
  final FoodReference food;
  final NutritionRepository nutrition;
  final DateTime when;
  final Json? current;
  final String? last;
  const _AmountSheet({
    required this.food,
    required this.nutrition,
    required this.when,
    this.current,
    this.last,
  });
  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  late final field = TextEditingController(
    text: widget.current == null
        ? widget.last ?? ''
        : widget.current!['quantity'] as String,
  );
  late bool weighed = widget.current?['quantityEvidence'] == 'measured';
  late Json? portion = widget.current?['portion'] is Map
      ? object(widget.current!['portion'])
      : null;
  double? kcal;
  bool invalid = false;
  int _generation = 0;

  FoodReference get food => widget.food;
  String get unit => food.basisUnit ?? 'g';

  /// The item as typed, or null while it is not a valid amount.
  Json? get input {
    final value = amountInput(
      food,
      quantity: decimal(field.text),
      when: widget.when,
      weighed: weighed,
      portion: portion,
      preparation: '${widget.current?['preparation'] ?? ''}',
    );
    return validFoodIntakeQuantity(food, value) ? value : null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_generation == 0) {
      field.text = context.displayDecimal(field.text);
      refresh();
    }
  }

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  Future<void> refresh() async {
    final g = ++_generation;
    final value = input, source = widget.nutrition;
    // The energy of the previous amount never stays beside the new one.
    if (kcal != null) setState(() => kcal = null);
    double? next;
    if (value != null && source is NutritionPreview) {
      try {
        next = nutrientsKcal(
          await (source as NutritionPreview).previewNutrients(
            food.id,
            food.versionId,
            value['quantity'] as String,
            unit,
          ),
        );
      } catch (_) {
        // Without the value, the sheet shows only the amount.
      }
    }
    if (mounted && g == _generation) setState(() => kcal = next);
  }

  void set(Json? value) {
    if (value == null) return;
    field.text = context.displayDecimal(value['quantity'] as String);
    setState(() {
      portion = value['portion'] == null ? null : object(value['portion']);
      invalid = false;
    });
    refresh();
  }

  void step(int direction) {
    final value = input;
    if (value != null) {
      set(steppedAmount(food, value, direction));
    } else if (direction > 0) {
      set(amountInput(food, quantity: '10', when: widget.when));
    }
  }

  void choose(FoodPortion p) {
    final quantity = derivedPortionQuantity(p, '1');
    if (quantity == null) return;
    set(
      amountInput(
        food,
        quantity: quantity,
        when: widget.when,
        portion: {
          'id': p.id,
          'label': p.label,
          'quantity': p.quantity,
          'unit': p.unit,
          'condition': p.condition,
          'sourceId': p.sourceId,
          'count': '1',
        },
      ),
    );
  }

  void done() {
    final value = input;
    if (value == null) {
      setState(() => invalid = true);
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final chosen = portion;
    Widget round(IconData icon, String tip, int direction) =>
        IconButton.filledTonal(
          tooltip: tip,
          constraints: const BoxConstraints.tightFor(width: 52, height: 52),
          onPressed: () => step(direction),
          icon: Icon(icon),
        );
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 +
            MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 14,
        children: [
          Row(
            spacing: 12,
            children: [
              FoodThumb(
                tacoName: food.name,
                sourceId: food.sourceId,
                icon: Icons.restaurant,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l('amountTitle'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      food.localizedName(context),
                      style: TextStyle(color: context.tf.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            spacing: 10,
            children: [
              round(Icons.remove, l('plateLess'), -1),
              Expanded(
                child: TextField(
                  key: const Key('amount-field'),
                  controller: field,
                  autofocus: widget.current == null && widget.last == null,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                    LengthLimitingTextInputFormatter(9),
                  ],
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: InputDecoration(
                    labelText: l('amountField'),
                    suffixText: unit,
                    errorText: invalid ? l('amountInvalid') : null,
                    errorMaxLines: 3,
                  ),
                  // Typing grams is no longer a number of measures.
                  onChanged: (_) {
                    setState(() {
                      portion = null;
                      invalid = false;
                    });
                    refresh();
                  },
                  onSubmitted: (_) => done(),
                ),
              ),
              round(Icons.add, l('plateMore'), 1),
            ],
          ),
          Semantics(
            liveRegion: true,
            child: Text(
              kcal == null
                  ? ''
                  : '${NumberFormat.decimalPattern(context.l10n.localeName).format(kcal!.round())} kcal',
              key: const Key('amount-kcal'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: context.tf.primary,
              ),
            ),
          ),
          if (food.portions.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final p in food.portions.take(6))
                  ChoiceChip(
                    label: Text(
                      chosen?['id'] == p.id
                          ? '${context.displayDecimal(chosen!['count'] as String)} × ${p.label}'
                          : '${p.label} (${context.displayDecimal(p.quantity)} ${p.unit})',
                    ),
                    selected: chosen?['id'] == p.id,
                    onSelected: (_) => choose(p),
                  ),
              ],
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: weighed,
            onChanged: (v) => setState(() => weighed = v),
            title: Text(l('amountWeighed')),
            subtitle: Text(l('amountWeighedHint')),
          ),
          MainAction(
            label: l('amountDone'),
            icon: Icons.check,
            onPressed: done,
          ),
        ],
      ),
    );
  }
}
