/// Meal examples from the Guia Alimentar para a População Brasileira
/// (Ministério da Saúde, 2ª ed., 2014, pp. 56–65: café da manhã, almoço,
/// jantar and pequenas refeições), each food matched to its TACO item
/// (4ª ed., 2011) by name. Examples whose foods TACO does not list
/// (feijoada, sopa de legumes, macarrão cozido) are left out, and a food
/// without a TACO item is dropped from its example (noted in [missing]).
/// The Guia gives no amounts, so no portion is suggested: the person
/// enters the amount when recording.
library;

/// Food groups of the Guia (chapter 3), plus coffee (a drink, not a group).
enum GuiaGroup {
  cereals,
  beans,
  roots,
  vegetables,
  fruits,
  nuts,
  milk,
  meatEggs,
  drinks,
}

class GuiaFood {
  final GuiaGroup group;

  /// The TACO item, exactly as the source names it.
  final String taco;
  const GuiaFood(this.group, this.taco);
}

class GuiaMeal {
  /// The example as the Guia captions it (pt-BR).
  final String caption;
  final List<GuiaFood> foods;

  /// Foods of the caption that TACO does not list.
  final List<String> missing;
  const GuiaMeal(this.caption, this.foods, {this.missing = const []});
}

const _cafe = GuiaFood(GuiaGroup.drinks, 'Café, infusão 10%');
const _leite = GuiaFood(GuiaGroup.milk, 'Leite, de vaca, integral');
const _banana = GuiaFood(GuiaGroup.fruits, 'Banana, prata, crua');
const _mamao = GuiaFood(GuiaGroup.fruits, 'Mamão, Papaia, cru');
const _cuscuz = GuiaFood(GuiaGroup.cereals, 'Cuscuz, de milho, cozido com sal');
const _queijo = GuiaFood(GuiaGroup.milk, 'Queijo, minas, frescal');
const _arroz = GuiaFood(GuiaGroup.cereals, 'Arroz, tipo 1, cozido');
const _feijao = GuiaFood(GuiaGroup.beans, 'Feijão, carioca, cozido');
const _alface = GuiaFood(GuiaGroup.vegetables, 'Alface, crespa, crua');
const _tomate = GuiaFood(GuiaGroup.vegetables, 'Tomate, com semente, cru');
const _ovo = GuiaFood(
  GuiaGroup.meatEggs,
  'Ovo, de galinha, inteiro, cozido/10minutos',
);
const _omelete = GuiaFood(GuiaGroup.meatEggs, 'Omelete, de queijo');
const _abobora = GuiaFood(GuiaGroup.vegetables, 'Abóbora, cabotian, cozida');
const _quiabo = GuiaFood(GuiaGroup.vegetables, 'Quiabo, cru');
const _repolho = GuiaFood(GuiaGroup.vegetables, 'Repolho, branco, cru');
const _laranja = GuiaFood(GuiaGroup.fruits, 'Laranja, baía, crua');
const _maca = GuiaFood(GuiaGroup.fruits, 'Maçã, Fuji, com casca, crua');

const guiaMeals = <String, List<GuiaMeal>>{
  'breakfast': [
    GuiaMeal('Café com leite, tapioca e banana', [
      _cafe,
      _leite,
      GuiaFood(GuiaGroup.roots, 'Tapioca, com manteiga'),
      _banana,
    ]),
    GuiaMeal('Leite, cuscuz, ovo de galinha e banana', [
      _leite,
      _cuscuz,
      _ovo,
      _banana,
    ]),
    GuiaMeal('Café, pão integral com queijo e ameixa', [
      _cafe,
      GuiaFood(GuiaGroup.cereals, 'Pão, trigo, forma, integral'),
      _queijo,
      GuiaFood(GuiaGroup.fruits, 'Ameixa, crua'),
    ]),
    GuiaMeal('Café com leite, bolo de milho e melão', [
      _cafe,
      _leite,
      GuiaFood(GuiaGroup.cereals, 'Bolo, pronto, milho'),
      GuiaFood(GuiaGroup.fruits, 'Melão, cru'),
    ]),
    GuiaMeal('Café com leite, pão de queijo e mamão', [
      _cafe,
      _leite,
      GuiaFood(GuiaGroup.roots, 'Pão, de queijo, assado'),
      _mamao,
    ]),
    GuiaMeal('Café com leite, bolo de mandioca, queijo e mamão', [
      _cafe,
      _leite,
      GuiaFood(GuiaGroup.roots, 'Bolo, pronto, aipim'),
      _queijo,
      _mamao,
    ]),
    GuiaMeal('Suco de laranja natural, pão francês com manteiga e mamão', [
      GuiaFood(GuiaGroup.fruits, 'Laranja, baía, suco'),
      GuiaFood(GuiaGroup.cereals, 'Pão, trigo, francês'),
      GuiaFood(GuiaGroup.milk, 'Manteiga, com sal'),
      _mamao,
    ]),
    GuiaMeal('Café com leite, cuscuz e manga', [
      _cafe,
      _leite,
      _cuscuz,
      GuiaFood(GuiaGroup.fruits, 'Manga, Tommy Atkins, crua'),
    ]),
  ],
  'lunch': [
    GuiaMeal(
      'Arroz, feijão, coxa de frango assada, beterraba e polenta com queijo',
      [
        _arroz,
        _feijao,
        GuiaFood(GuiaGroup.meatEggs, 'Frango, coxa, com pele, assada'),
        GuiaFood(GuiaGroup.vegetables, 'Beterraba, cozida'),
        GuiaFood(GuiaGroup.cereals, 'Polenta, pré-cozida'),
      ],
    ),
    GuiaMeal(
      'Salada de tomate, arroz, feijão, bife grelhado e salada de frutas',
      [
        _tomate,
        _arroz,
        _feijao,
        GuiaFood(
          GuiaGroup.meatEggs,
          'Carne, bovina, contra-filé, sem gordura, grelhado',
        ),
      ],
      missing: ['salada de frutas'],
    ),
    GuiaMeal('Arroz, feijão, omelete e jiló refogado', [
      _arroz,
      _feijao,
      _omelete,
      GuiaFood(GuiaGroup.vegetables, 'Jiló, cru'),
    ]),
    GuiaMeal('Alface, arroz, lentilha, pernil, batata, repolho e abacaxi', [
      _alface,
      _arroz,
      GuiaFood(GuiaGroup.beans, 'Lentilha, cozida'),
      GuiaFood(GuiaGroup.meatEggs, 'Porco, pernil, assado'),
      GuiaFood(GuiaGroup.roots, 'Batata, inglesa, cozida'),
      _repolho,
      GuiaFood(GuiaGroup.fruits, 'Abacaxi, cru'),
    ]),
    GuiaMeal('Alface, tomate, feijão, farinha de mandioca, peixe e cocada', [
      _alface,
      _tomate,
      _feijao,
      GuiaFood(GuiaGroup.roots, 'Farinha, de mandioca, torrada'),
      GuiaFood(GuiaGroup.meatEggs, 'Merluza, filé, assado'),
      GuiaFood(GuiaGroup.fruits, 'Cocada branca'),
    ]),
    GuiaMeal('Alface e tomate, arroz, feijão, berinjela e suco de cupuaçu', [
      _alface,
      _tomate,
      _arroz,
      _feijao,
      GuiaFood(GuiaGroup.vegetables, 'Berinjela, cozida'),
      GuiaFood(GuiaGroup.fruits, 'Cupuaçu, polpa, congelada'),
    ]),
    GuiaMeal(
      'Arroz, feijão, angu, abóbora, quiabo e mamão',
      [_arroz, _feijao, _abobora, _quiabo, _mamao],
      missing: ['angu'],
    ),
  ],
  'dinner': [
    GuiaMeal('Arroz, feijão, fígado bovino e abobrinha refogada', [
      _arroz,
      _feijao,
      GuiaFood(GuiaGroup.meatEggs, 'Carne, bovina, fígado, grelhado'),
      GuiaFood(GuiaGroup.vegetables, 'Abobrinha, italiana, refogada'),
    ]),
    GuiaMeal('Salada de folhas, arroz, feijão, ovo e maçã', [
      _alface,
      _arroz,
      _feijao,
      _ovo,
      _maca,
    ]),
    GuiaMeal('Arroz, feijão, coxa de frango, repolho, moranga e laranja', [
      _arroz,
      _feijao,
      GuiaFood(GuiaGroup.meatEggs, 'Frango, coxa, sem pele, cozida'),
      _repolho,
      GuiaFood(GuiaGroup.vegetables, 'Abóbora, moranga, refogada'),
      _laranja,
    ]),
    GuiaMeal('Alface, tomate, arroz, feijão, omelete e mandioca de forno', [
      _alface,
      _tomate,
      _arroz,
      _feijao,
      _omelete,
      GuiaFood(GuiaGroup.roots, 'Mandioca, cozida'),
    ]),
    GuiaMeal('Arroz, feijão e carne moída com legumes', [
      _arroz,
      _feijao,
      GuiaFood(GuiaGroup.meatEggs, 'Carne, bovina, acém, moído, cozido'),
    ]),
    GuiaMeal(
      'Arroz, feijão, peito de frango, abóbora com quiabo e compota de jenipapo',
      [
        _arroz,
        _feijao,
        GuiaFood(GuiaGroup.meatEggs, 'Frango, peito, sem pele, grelhado'),
        _abobora,
        _quiabo,
      ],
      missing: ['compota de jenipapo'],
    ),
  ],
  'snack': [
    GuiaMeal('Iogurte com frutas', [
      GuiaFood(GuiaGroup.milk, 'Iogurte, natural'),
      _banana,
    ]),
    GuiaMeal('Leite batido com frutas', [_leite, _mamao]),
    GuiaMeal('Castanhas', [
      GuiaFood(GuiaGroup.nuts, 'Castanha-do-Brasil, crua'),
    ]),
    GuiaMeal('Salada de frutas', [_banana, _maca, _mamao, _laranja]),
  ],
};

/// The Guia examples for a meal of the day (snacks share one list).
List<GuiaMeal> guiaMealsFor(String kind) =>
    guiaMeals[kind] ?? guiaMeals['snack']!;

/// Every food of [group] in the Guia examples, without repeats, for
/// "Trocar".
List<GuiaFood> guiaFoodsIn(GuiaGroup group) {
  final seen = <String>{};
  return [
    for (final meals in guiaMeals.values)
      for (final meal in meals)
        for (final food in meal.foods)
          if (food.group == group && seen.add(food.taco)) food,
  ];
}
