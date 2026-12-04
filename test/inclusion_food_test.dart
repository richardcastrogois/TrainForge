import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/features/nutrition/domain/eating_style.dart';
import 'package:trainforge/features/nutrition/domain/guia_meals.dart';
import 'package:trainforge/features/nutrition/domain/regional_foods.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';

void main() {
  test('new practices mark the TACO items that contain them', () {
    expect(worstFit({'no_blood'}, 'Sarapatel')!.$1, Fit.conflict);
    expect(worstFit({'no_alcohol'}, 'Cerveja, pilsen 2')!.$1, Fit.conflict);
    expect(worstFit({'no_alcohol'}, 'Cana, aguardente 1')!.$1, Fit.conflict);
    expect(
      worstFit({'no_caffeine'}, 'Refrigerante, tipo cola')!.$1,
      Fit.conflict,
    );
    expect(
      worstFit({'no_coffee_tea'}, 'Chá, erva-doce, infusão 5%')!.$1,
      Fit.conflict,
    );
    // Herbal tea has no caffeine.
    expect(worstFit({'no_caffeine'}, 'Chá, erva-doce, infusão 5%'), isNull);
    expect(worstFit({'no_beef'}, 'Dobradinha')!.$1, Fit.conflict);
    expect(worstFit({'no_beef'}, 'Porco, lombo, assado'), isNull);
    expect(worstFit({'no_red_meat'}, 'Quibe, frito')!.$1, Fit.conflict);
    // Dishes made with pork or seafood.
    expect(worstFit({'no_pork'}, 'Feijão tropeiro mineiro')!.$1, Fit.conflict);
    expect(worstFit({'no_seafood'}, 'Acarajé')!.$1, Fit.conflict);
    // Gelatin is animal: not vegetarian.
    expect(
      worstFit({'vegetarian'}, 'Gelatina, sabores variados, pó')!.$1,
      Fit.conflict,
    );
    // A plain bread is not "sem informação" for a simple exclusion.
    expect(worstFit({'no_pork'}, 'Pão, trigo, francês'), isNull);
    expect(worstFit({'vegan'}, 'Pão, trigo, francês')!.$1, Fit.unknown);
  });

  test('avoided foods match every variety and need no reason', () {
    final avoid = {'Abóbora, cabotian, cozida'};
    expect(worstFit(const {}, 'Abóbora, moranga, crua', avoid: avoid), (
      Fit.conflict,
      'avoid',
    ));
    expect(
      worstFit(const {}, 'Abobrinha, italiana, crua', avoid: avoid),
      isNull,
    );
  });

  test('home foods come by region and group, never inferred', () {
    expect(homeFoodsIn(const {}, GuiaGroup.fruits), isEmpty);
    final nordeste = homeFoodsIn({'nordeste'}, GuiaGroup.cereals);
    expect(nordeste.map((f) => f.taco), ['Cuscuz, de milho, cozido com sal']);
    expect(isHomeFood({'sul'}, 'Pinhão, cozido'), isTrue);
    expect(isHomeFood({'norte'}, 'Pinhão, cozido'), isFalse);
  });

  test('profile keeps the new answers and drops unknown values', () {
    final p = OnboardingProfile.fromJson({
      'avoidFoods': ['Quiabo, cru', '', 42],
      'homeRegions': ['sul', 'marte'],
      'figureBody': 'bust',
      'figureHair': 'cacheado',
      'figureAge': 'idosa',
      'figureTone': 7,
      'eatingStyle': ['no_blood', 'unknown'],
    });
    expect(p.avoidFoods, {'Quiabo, cru'});
    expect(p.homeRegions, {'sul'});
    expect(p.eatingStyle, {'no_blood'});
    expect(OnboardingProfile.fromJson(p.toJson()).toJson(), p.toJson());
    expect(OnboardingProfile.fromJson({'figureTone': 12}).figureTone, isNull);
    final cleared = p.copyWith(clearAbout: true);
    expect(cleared.avoidFoods, isEmpty);
    expect(cleared.homeRegions, isEmpty);
    expect(cleared.figureBody, isNull);
  });
}
