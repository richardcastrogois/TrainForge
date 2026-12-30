import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/features/food_reference/domain/food_reference.dart';
import 'package:trainforge/features/nutrition/domain/exact_nutrition.dart';
import 'package:trainforge/features/nutrition/domain/nutrition.dart';
import 'package:trainforge/features/nutrition/presentation/meal_controllers.dart';
import 'package:trainforge/features/nutrition/presentation/meal_draft_page.dart';
import 'package:trainforge/features/nutrition/domain/usual_meals.dart';
import 'package:trainforge/features/nutrition/presentation/amount_sheet.dart';
import 'package:trainforge/features/nutrition/presentation/meals_today_page.dart';
import 'package:trainforge/features/nutrition/presentation/swap_food_page.dart';
import 'food_reference_test.dart' show fixtureFood;
import 'meals_client_test.dart' show FixtureMeals, sourceId;
import 'meals_ui_test.dart' show mealShell;
import 'nutrition_test.dart' show FakeNutrition;

/// Scales the same way the offline diary does: 52 kcal and 1,2 g of
/// protein per 100 g, no fat value in the source.
class PreviewNutrition extends FakeNutrition implements NutritionPreview {
  final asked = <String>[];
  @override
  Future<List<Json>> previewNutrients(
    String foodId,
    String foodVersion,
    String quantity,
    String unit,
  ) async {
    asked.add(quantity);
    return scaleCanonical(
      {
        'basis': {'quantity': '100', 'unit': 'g'},
        'canonicalNutrients': [
          {
            'nutrientId': 'energy_kcal',
            'unit': 'kcal',
            'state': 'numeric',
            'value': '52',
          },
          {
            'nutrientId': 'protein_g',
            'unit': 'g',
            'state': 'numeric',
            'value': '1.2',
          },
          {'nutrientId': 'fat_g', 'unit': 'g', 'state': 'missing'},
        ],
      },
      quantity,
      unit,
    );
  }
}

/// Answers only when told, one amount at a time.
class _SlowPreview extends PreviewNutrition {
  final _waiting = <String, List<Completer<List<Json>>>>{};
  @override
  Future<List<Json>> previewNutrients(
    String foodId,
    String foodVersion,
    String quantity,
    String unit,
  ) {
    final answer = Completer<List<Json>>();
    (_waiting[quantity] ??= []).add(answer);
    return answer.future;
  }

  void answer(String quantity, String kcal) {
    for (final c in _waiting.remove(quantity)!) {
      c.complete([
        {
          'nutrientId': 'energy_kcal',
          'unit': 'kcal',
          'state': 'numeric',
          'value': kcal,
          'exactFraction': kcal,
        },
      ]);
    }
  }
}

class _Usual extends PreviewNutrition implements MealHistory {
  final List<PastMeal> meals;
  Completer<void>? hold;
  _Usual(this.meals);
  @override
  Future<List<PastMeal>> mealsSince(DateTime since) async => meals;
  @override
  Future<FoodReference?> knownFood(String id, String version) async {
    await hold?.future;
    return FoodReference.fromJson({
      ...fixtureFood(id),
      'basis': {'quantity': '100', 'unit': 'g'},
    });
  }
}

void main() {
  FoodReference food([String? id]) => FoodReference.fromJson({
    ...fixtureFood(id ?? sourceId),
    'basis': {'quantity': '100', 'unit': 'g'},
  });
  Json past(String id, String quantity, {String unit = 'g'}) => {
    'foodId': id,
    'foodVersion': 'v',
    'quantity': quantity,
    'unit': unit,
    'calculation': {
      'food': {'id': id, 'versionId': 'v', 'nameOriginal': 'Comida $id'},
      'nutrients': <Json>[],
    },
  };

  Future<(PreviewNutrition, FixtureMeals)> open(
    WidgetTester t, {
    PreviewNutrition? diary,
    FoodReference? pick,
  }) async {
    final changes = ChangeNotifier();
    addTearDown(changes.dispose);
    final nutrition = diary ?? PreviewNutrition(), meals = FixtureMeals();
    t.view.physicalSize = const Size(420, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      mealShell(
        const Locale('pt', 'BR'),
        MealDraftPage(
          repository: meals,
          nutrition: nutrition,
          accountId: 'a',
          currentAccountId: () => 'a',
          sessionChanges: changes,
          chooseFood: (_) async => pick ?? food(),
          initialWhen: DateTime(2026, 11, 28, 13),
          initialTitle: 'Almoço',
          kind: 'lunch',
          now: () => DateTime(2026, 11, 28, 13),
        ),
      ),
    );
    await t.pumpAndSettle();
    return (nutrition, meals);
  }

  Future<void> amount(WidgetTester t, String value) async {
    await t.enterText(find.byKey(const Key('amount-field')), value);
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Pronto'));
    await t.tap(find.text('Pronto'));
    await t.pumpAndSettle();
  }

  testWidgets('typing the grams recomputes the energy and saves in one tap', (
    t,
  ) async {
    final (nutrition, meals) = await open(t);
    expect(find.text('Almoço'), findsOneWidget);
    await t.tap(find.text('Buscar'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('amount-field')), '200');
    await t.pumpAndSettle();
    // The sheet already shows what this amount gives.
    expect(
      t.widget<Text>(find.byKey(const Key('amount-kcal'))).data,
      '104 kcal',
    );
    await amount(t, '200');
    // 200 g → 104 kcal and 2,4 g of protein; fat is not in the source, so
    // its total stays blank instead of zero.
    expect(find.text('104'), findsOneWidget);
    expect(find.text('2,4 g'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(2));
    expect(find.textContaining('sem esse dado na fonte'), findsOneWidget);

    await t.tap(find.byTooltip('Aumentar a porção'));
    await t.pumpAndSettle();
    expect(find.text('109'), findsOneWidget);
    // Ate less than planned: the amount itself opens the number.
    await t.tap(find.text('210 g'));
    await t.pumpAndSettle();
    await amount(t, '87,5');
    expect(find.text('87,5 g'), findsOneWidget);
    expect(find.text('46'), findsOneWidget);
    expect(nutrition.asked.last, '87.5');
    expect(meals.writes, isEmpty, reason: 'nothing saved before the button');

    await t.tap(find.text('Salvar almoço'));
    await t.pumpAndSettle();
    final sent = meals.writes.single;
    expect(sent['reviewed'], isTrue);
    expect((sent['items'] as List).single['quantity'], '87.5');
    expect(t.takeException(), isNull);
  });

  testWidgets('an answer for another amount never shows as this one', (
    t,
  ) async {
    final slow = _SlowPreview();
    await open(t, diary: slow);
    await t.tap(find.text('Buscar'));
    await t.pumpAndSettle();
    await amount(t, '100');
    await t.tap(find.byTooltip('Aumentar a porção'));
    await t.pumpAndSettle();
    slow.answer('100', '52'); // the old amount answers late
    await t.pumpAndSettle();
    expect(find.text('52'), findsNothing);
    slow.answer('110', '57');
    await t.pumpAndSettle();
    expect(find.text('57'), findsOneWidget);
  });

  testWidgets('a meal eaten before fills the plate; what is unknown is asked', (
    t,
  ) async {
    final diary = _Usual([
      for (final (day, foods) in [
        (27, ['1', '2']),
        (26, ['2', '1']),
        (20, ['3']),
      ])
        PastMeal('Almoço', DateTime(2026, 11, day, 12), [
          // The second food was in ml: today's food is in grams.
          for (final id in foods) past(id, '150', unit: id == '2' ? 'ml' : 'g'),
        ]),
    ]);
    final (_, meals) = await open(t, diary: diary);
    expect(find.textContaining('2 vezes'), findsOneWidget);
    await t.tap(find.textContaining('2 vezes'));
    await t.pumpAndSettle();
    expect(find.text('150 g'), findsOneWidget);
    expect(find.text('quanto?'), findsOneWidget);
    expect(find.textContaining('1 sem quantidade'), findsOneWidget);

    // Saving asks the missing one; closing the question keeps the plate.
    await t.tap(find.text('Salvar almoço'));
    await t.pumpAndSettle();
    expect(find.text('Quanto você comeu?'), findsOneWidget);
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    expect(meals.writes, isEmpty);
    expect(find.text('quanto?'), findsOneWidget);
    expect(find.text('150 g'), findsOneWidget);

    await t.tap(find.text('Salvar almoço'));
    await t.pumpAndSettle();
    await amount(t, '80');
    expect((meals.writes.single['items'] as List).map((i) => i['quantity']), [
      '150',
      '80',
    ]);
  });

  testWidgets('a suggestion that arrives late does not replace the plate', (
    t,
  ) async {
    final diary = _Usual([
      PastMeal('Almoço', DateTime(2026, 11, 27, 12), [past('1', '150')]),
    ])..hold = Completer();
    await open(t, diary: diary);
    await t.tap(find.textContaining('última vez'));
    await t.pump();
    await t.tap(find.text('Buscar'));
    await t.pumpAndSettle();
    await amount(t, '90');
    diary.hold!.complete();
    await t.pumpAndSettle();
    expect(find.text('90 g'), findsOneWidget);
    expect(find.text('150 g'), findsNothing);
  });

  testWidgets('a suggestion alone is not a draft; a changed one is', (t) async {
    final controller = MealDraftController(
      repository: FixtureMeals(),
      accountId: 'a',
      currentAccountId: () => 'a',
      occurredAt: DateTime(2026, 11, 28, 13),
    );
    addTearDown(controller.dispose);
    controller.fill([MealDraftItem(food(), null)]);
    expect(controller.dirty, isFalse);
    controller.setReviewed(true);
    await controller.submit();
    expect(controller.confirmed, isNull, reason: 'no amount, nothing sent');
    controller.replace(
      0,
      food(),
      amountInput(food(), quantity: '10', when: controller.when),
    );
    expect(controller.dirty, isTrue);
  });

  test('usual meals: same foods in any order, most repeated first', () {
    PastMeal meal(int day, String title, List<String> foods) => PastMeal(
      title,
      DateTime(2026, 11, day, 12),
      [for (final f in foods) past(f, '$day')],
    );
    final meals = [
      meal(28, 'Almoço', ['c']),
      meal(27, 'Lunch', ['a', 'b']),
      meal(25, 'Almoço', ['b', 'a']),
      meal(24, 'Jantar', ['c']),
      meal(23, 'Almoço', ['c', 'd']),
    ];
    final usual = usualMeals(
      meals,
      kind: 'lunch',
      kindOf: (m) => mealKindOf(m.title) ?? 'none',
    );
    expect(usual.map((u) => (u.times, u.last.at.day)), [
      (2, 27),
      (1, 28),
      (1, 23),
    ]);
    expect(lastAmounts(meals)['b'], ('27', 'g'));
  });

  test('− and + keep exact decimals and never reach zero', () {
    final input = amountInput(food(), quantity: '12.5', when: DateTime(2026));
    expect(steppedAmount(food(), input, 1)!['quantity'], '22.5');
    expect(steppedAmount(food(), input, -1)!['quantity'], '2.5');
    expect(steppedAmount(food(), {...input, 'quantity': '10'}, -1), isNull);
    // Another food keeps the amount only with the same unit.
    expect(sameAmount(food('x'), input, DateTime(2026))!['foodId'], 'x');
    expect(
      sameAmount(food('x'), {...input, 'unit': 'ml'}, DateTime(2026)),
      isNull,
    );
  });

  test(
    'the picked meal is saved with its name and time, on every food',
    () async {
      final repository = FixtureMeals();
      final food = FoodReference.fromJson({
        ...fixtureFood(sourceId),
        'basis': {'quantity': '100', 'unit': 'g'},
      });
      final controller = MealDraftController(
        repository: repository,
        accountId: 'a',
        currentAccountId: () => 'a',
        occurredAt: DateTime(2026, 11, 28, 20),
        title: 'Almoço',
      );
      addTearDown(controller.dispose);
      expect(controller.dirty, isFalse, reason: 'a picked name is no draft');
      controller.add(food, {
        'foodId': food.id,
        'foodVersion': food.versionId,
        'quantity': '100',
        'unit': 'g',
        'preparation': '',
        'quantityEvidence': 'estimated',
        'revision': 0,
        'occurredAt': DateTime(2026, 11, 28, 20).toUtc().toIso8601String(),
        'timezone': '-03:00',
      });
      final yesterday = DateTime(2026, 11, 27, 12);
      controller.setWhen(yesterday);
      // Added or changed after the plate's time was picked, with another one.
      final late = {
        ...controller.items.single.input,
        'occurredAt': DateTime(2026, 11, 29, 8).toUtc().toIso8601String(),
      };
      controller
        ..replace(0, food, late)
        ..add(food, late)
        ..setReviewed(true);
      await controller.submit();
      final sent = repository.writes.single;
      expect(sent['title'], 'Almoço');
      final at = yesterday.toUtc().toIso8601String();
      expect(sent['occurredAt'], at);
      expect((sent['items'] as List).map((i) => (i as Map)['occurredAt']), [
        at,
        at,
      ]);
    },
  );
}
