import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/features/nutrition/domain/guia_meals.dart';
import 'package:trainforge/features/nutrition/presentation/meals_today_page.dart';

void main() {
  test('every meal of a goal has Guia examples with foods', () {
    for (final meals in [4, 5]) {
      for (final kind in mealKinds(meals)) {
        final examples = guiaMealsFor(kind);
        expect(examples, isNotEmpty, reason: kind);
        for (final e in examples) {
          expect(e.foods, isNotEmpty, reason: e.caption);
        }
      }
    }
  });

  test('swap options stay inside the food group', () {
    for (final group in GuiaGroup.values) {
      for (final food in guiaFoodsIn(group)) {
        expect(food.group, group);
      }
    }
    expect(guiaFoodsIn(GuiaGroup.beans).map((f) => f.taco), [
      'Feijão, carioca, cozido',
      'Lentilha, cozida',
    ]);
  });
}
