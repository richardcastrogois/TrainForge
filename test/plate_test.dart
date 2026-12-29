import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/features/food_reference/domain/food_reference.dart';
import 'package:trainforge/features/nutrition/domain/exact_nutrition.dart';
import 'package:trainforge/features/nutrition/domain/nutrition.dart';
import 'package:trainforge/features/nutrition/presentation/meal_controllers.dart';
import 'package:trainforge/features/nutrition/presentation/meal_draft_page.dart';
import 'package:trainforge/l10n/generated/app_localizations.dart';
import 'food_reference_test.dart' show fixtureFood;
import 'meals_client_test.dart' show FixtureMeals, sourceId;
import 'meals_ui_test.dart' show mealShell, scrollFormTo;
import 'nutrition_localization_test.dart' show reach;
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

void main() {
  testWidgets(
    'the plate adds up the source values and - + change the portion',
    (t) async {
      const locale = Locale('pt', 'BR');
      final strings = lookupAppLocalizations(locale);
      final changes = ChangeNotifier();
      addTearDown(changes.dispose);
      final nutrition = PreviewNutrition();
      final food = FoodReference.fromJson({
        ...fixtureFood(sourceId),
        'basis': {'quantity': '100', 'unit': 'g'},
      });
      await t.pumpWidget(
        mealShell(
          locale,
          MealDraftPage(
            repository: FixtureMeals(),
            nutrition: nutrition,
            accountId: 'a',
            currentAccountId: () => 'a',
            sessionChanges: changes,
            chooseFood: (_) async => food,
            initialWhen: DateTime(2026, 11, 28, 13),
          ),
        ),
      );
      await t.pumpAndSettle();
      // 13:00 is lunch.
      expect(find.text('Almoço'), findsWidgets);
      await reach(t, find.text(strings.addMealItem));
      await t.tap(find.text(strings.addMealItem));
      await t.pumpAndSettle();
      await reach(t, find.byKey(const Key('entry-quantity')));
      await t.enterText(find.byKey(const Key('entry-quantity')), '200');
      FocusManager.instance.primaryFocus?.unfocus();
      await scrollFormTo(t, find.text(strings.estimatedChoice));
      await t.tap(find.text(strings.estimatedChoice));
      await t.pumpAndSettle();
      await scrollFormTo(t, find.text(strings.addMealItem));
      await t.tap(find.text(strings.addMealItem));
      await t.pumpAndSettle();
      Future<void> top() async {
        await t.fling(find.byType(ListView), const Offset(0, 3000), 4000);
        await t.pumpAndSettle();
      }

      await top();
      // 200 g → 104 kcal and 2,4 g of protein; fat is not in the source, so
      // its total stays blank instead of zero.
      expect(find.text('104'), findsOneWidget); // the plate total
      expect(find.text('2,4 g'), findsOneWidget);
      // Carbohydrate (absent) and fat (missing) stay blank.
      expect(find.text('—'), findsNWidgets(2));
      expect(find.textContaining('sem esse dado na fonte'), findsOneWidget);
      await reach(t, find.byTooltip('Aumentar a porção'));
      await t.tap(find.byTooltip('Aumentar a porção'));
      await t.pumpAndSettle();
      expect(nutrition.asked.last, '210');
      await top();
      expect(find.text('109'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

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
