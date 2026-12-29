/// "Seu jeito de comer" and fasting. Nothing here blocks a meal: the app
/// only marks, in the meal plans, a food that does not fit a choice, and
/// says "sem informação" when the food's data cannot tell.
///
/// What a TACO item contains comes from its name (TACO 4th ed.), e.g.
/// "Porco, pernil, assado" is pork; prepared foods whose recipe the name
/// does not give (cakes, breads, cheese bread, cocada) are unknown for
/// vegan, halal and kosher. Halal and kosher also depend on slaughter and
/// certification, which no catalog item records: meat and poultry are
/// "sem informação" for them, pork is a clear "não combina".
library;

/// The choices, in the order the chips show. Each one is a practice
/// (what the person does not eat), never a belief or an identity.
const eatingStyles = [
  'no_pork',
  'vegetarian',
  'vegan',
  'halal',
  'kosher',
  'no_seafood',
  'no_red_meat',
  'no_beef',
  'no_blood',
  'no_alcohol',
  'no_caffeine',
  'no_coffee_tea',
];

/// What a food is made of, as far as its TACO name tells.
enum FoodTag {
  pork,
  beef,
  poultry,
  fish,
  seafood,
  egg,
  dairy,
  blood,
  alcohol,
  caffeine,
  coffeeTea,
  gelatin,
  honey,

  /// Fish without scales (catfish, shark), not kosher.
  scaleless,
  unknownMix,
}

/// Tags of a TACO item (4th ed., 2011), from its name and, for mixed
/// preparations, from what the dish is made of in the usual recipe. When
/// the recipe varies (cakes, breads, biscuits, pastries), [FoodTag.unknownMix]
/// says the app cannot tell, so strict choices show "sem informação".
Set<FoodTag> tagsFor(String taco) {
  final n = taco.toLowerCase();
  final out = <FoodTag>{};
  bool has(String w) => n.contains(w);
  bool starts(String p) => n.startsWith(p);
  void add(FoodTag t) => out.add(t);

  // Pork and pork products, and dishes made with them.
  if (starts('porco') ||
      starts('toucinho') ||
      starts('lingüiça, porco') ||
      starts('presunto') ||
      starts('apresuntado') ||
      starts('mortadela') ||
      starts('salame') ||
      starts('sarapatel') ||
      starts('maniçoba') ||
      starts('virado à paulista') ||
      starts('feijão tropeiro')) {
    add(FoodTag.pork);
  }
  // Beef, beef products and dishes.
  if (starts('carne, bovina') ||
      starts('hambúrguer, bovino') ||
      starts('quibe') ||
      starts('dobradinha') ||
      starts('barreado') ||
      starts('arroz carreteiro') ||
      starts('vaca atolada') ||
      starts('bife à cavalo') ||
      starts('estrogonofe de carne') ||
      starts('macarrão, molho bolognesa') ||
      starts('caldo de carne') ||
      starts('geléia, mocotó') ||
      starts('croquete, de carne') ||
      starts('pastel, de carne') ||
      starts('charuto, de repolho')) {
    add(FoodTag.beef);
  }
  if (starts('frango') ||
      starts('peru') ||
      starts('lingüiça, frango') ||
      starts('caldo de galinha') ||
      has('de frango')) {
    add(FoodTag.poultry);
  }
  const fish = [
    'abadejo',
    'atum',
    'bacalhau',
    'cação',
    'corimba',
    'corvina',
    'dourada',
    'lambari',
    'manjuba',
    'merluza',
    'pescada',
    'pintado',
    'porquinho',
    'salmão',
    'sardinha',
    'tucunaré',
  ];
  if (fish.any(starts)) add(FoodTag.fish);
  if (starts('cação') || starts('pintado') || starts('dourada')) {
    add(FoodTag.scaleless);
  }
  if (starts('mel,')) add(FoodTag.honey);
  if (starts('camarão') ||
      starts('caranguejo') ||
      starts('acarajé') ||
      starts('vatapá') ||
      starts('tacacá') ||
      starts('cuxá')) {
    add(FoodTag.seafood);
  }
  if (starts('ovo') ||
      starts('omelete') ||
      starts('quindim') ||
      starts('maionese') ||
      has('com maionese') ||
      has('com ovos') ||
      starts('bife à cavalo') ||
      starts('salpicão')) {
    add(FoodTag.egg);
  }
  if (starts('leite, de vaca') ||
      starts('leite, de cabra') ||
      starts('leite, condensado') ||
      starts('leite, fermentado') ||
      starts('queijo') ||
      starts('iogurte') ||
      starts('manteiga') ||
      starts('creme de leite') ||
      starts('bebida láctea') ||
      starts('doce, de leite') ||
      starts('farinha, láctea') ||
      starts('canjica, com leite') ||
      starts('chocolate, ao leite') ||
      starts('capuccino') ||
      starts('omelete, de queijo') ||
      starts('pastel, de queijo') ||
      starts('estrogonofe') ||
      starts('tapioca, com manteiga') ||
      starts('pão, de queijo')) {
    add(FoodTag.dairy);
  }
  if (starts('sarapatel')) add(FoodTag.blood);
  if (starts('cana, aguardente') || starts('cerveja')) add(FoodTag.alcohol);
  if (starts('café') ||
      starts('capuccino') ||
      starts('chá, preto') ||
      starts('chá, mate')) {
    add(FoodTag.caffeine);
    add(FoodTag.coffeeTea);
  }
  if (starts('chá, erva-doce')) add(FoodTag.coffeeTea);
  if (starts('chocolate') ||
      starts('achocolatado') ||
      starts('leite, de vaca, achocolatado') ||
      starts('cacau') ||
      starts('refrigerante, tipo cola') ||
      starts('refrigerante, tipo guaraná') ||
      has('xarope de guaraná') ||
      starts('biscoito, doce, recheado com chocolate') ||
      starts('biscoito, doce, wafer, recheado de chocolate') ||
      starts('bolo, pronto, chocolate')) {
    add(FoodTag.caffeine);
  }
  if (starts('gelatina') || starts('geléia, mocotó') || starts('maria mole')) {
    add(FoodTag.gelatin);
  }
  // Recipes that vary: the name does not tell what is inside.
  const mixed = [
    'biscoito',
    'bolo',
    'pão',
    'pastel',
    'torrada',
    'lasanha',
    'macarrão',
    'cereais',
    'cereal matinal',
    'mingau',
    'curau',
    'pamonha',
    'nhoque',
    'seleta',
    'coxinha',
    'empada',
    'croquete',
    'chocolate',
    'cocada',
    'yakisoba',
    'charuto',
    'baião de dois',
    'bolinho de arroz',
    'cuscuz, paulista',
    'farofa',
    'mandioca, farofa',
    'quibebe',
    'tabule',
    'caldo de',
    'tempero',
    'chantilly',
    'maria mole',
    'pé-de-moleque',
    'paçoca',
    'quindim',
  ];
  if (mixed.any(starts)) add(FoodTag.unknownMix);
  return out;
}

enum Fit { ok, unknown, conflict }

/// How a food fits one choice.
Fit fitFor(String style, Set<FoodTag> tags) {
  bool has(FoodTag t) => tags.contains(t);
  final mix = has(FoodTag.unknownMix);
  final meat = has(FoodTag.pork) || has(FoodTag.beef) || has(FoodTag.poultry);
  final animal = meat || has(FoodTag.fish) || has(FoodTag.seafood);
  // Simple exclusions: the name tells or it does not; no "sem
  // informação" for every bread or cake.
  Fit plain(bool conflict) => conflict ? Fit.conflict : Fit.ok;
  Fit either(bool conflict) => conflict
      ? Fit.conflict
      : mix
      ? Fit.unknown
      : Fit.ok;
  return switch (style) {
    'no_pork' => plain(has(FoodTag.pork)),
    'no_red_meat' => plain(has(FoodTag.pork) || has(FoodTag.beef)),
    'no_beef' => plain(has(FoodTag.beef)),
    'no_seafood' => plain(has(FoodTag.seafood)),
    'no_blood' => plain(has(FoodTag.blood)),
    'no_alcohol' => plain(has(FoodTag.alcohol)),
    'no_caffeine' => plain(has(FoodTag.caffeine)),
    'no_coffee_tea' => plain(has(FoodTag.coffeeTea)),
    'vegetarian' => either(animal || has(FoodTag.gelatin)),
    'vegan' => either(
      animal ||
          has(FoodTag.egg) ||
          has(FoodTag.dairy) ||
          has(FoodTag.gelatin) ||
          has(FoodTag.honey),
    ),
    'halal' =>
      has(FoodTag.pork) || has(FoodTag.alcohol) || has(FoodTag.blood)
          ? Fit.conflict
          : has(FoodTag.beef) ||
                has(FoodTag.poultry) ||
                has(FoodTag.gelatin) ||
                mix
          ? Fit.unknown
          : Fit.ok,
    'kosher' =>
      has(FoodTag.pork) ||
              has(FoodTag.seafood) ||
              has(FoodTag.blood) ||
              has(FoodTag.scaleless) ||
              (meat && has(FoodTag.dairy))
          ? Fit.conflict
          : meat || has(FoodTag.fish) || has(FoodTag.gelatin) || mix
          ? Fit.unknown
          : Fit.ok,
    _ => Fit.ok,
  };
}

/// The base name of a TACO item ("Feijão, carioca, cozido" → "Feijão"),
/// how "Alimentos que eu evito" matches every variety of a food.
String foodBase(String taco) => taco.split(',').first.trim().toLowerCase();

/// Whether the person marked this food (or its base) to avoid.
bool avoided(Set<String> avoid, String taco) =>
    avoid.isNotEmpty &&
    (avoid.contains(taco) || avoid.map(foodBase).contains(foodBase(taco)));

/// The worst fit of a food across the person's choices, with the choice
/// that caused it; null when everything fits. A food in [avoid] is always
/// a conflict, reported as the choice `avoid`.
(Fit, String)? worstFit(
  Set<String> styles,
  String taco, {
  Set<String> avoid = const {},
  bool known = true,
}) {
  if (avoided(avoid, taco)) return (Fit.conflict, 'avoid');
  if (!known) {
    final style = eatingStyles.where(styles.contains).firstOrNull;
    return style == null ? null : (Fit.unknown, style);
  }
  final tags = tagsFor(taco);
  (Fit, String)? worst;
  for (final style in eatingStyles) {
    if (!styles.contains(style)) continue;
    final fit = fitFor(style, tags);
    if (fit == Fit.ok) continue;
    if (worst == null || fit.index > worst.$1.index) worst = (fit, style);
  }
  return worst;
}

/// Kinds of fasting the person can name; the hours are always theirs
/// (the app does not compute sunrise or sunset).
const fastKinds = ['ramadan', 'lent', 'own'];

/// Lent has days, not hours (Code of Canon Law, can. 1249–1253): the app
/// explains them and never counts a daily window.
bool fastHasHours(String kind) => kind != 'lent';

/// "HH:mm" to minutes since midnight; null when malformed.
int? minutesOf(String? hhmm) {
  final m = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(hhmm ?? '');
  if (m == null) return null;
  final h = int.parse(m.group(1)!), min = int.parse(m.group(2)!);
  return h < 24 && min < 60 ? h * 60 + min : null;
}

/// Whether [now] falls inside the fasting window (it may cross midnight).
bool fastingAt(String? kind, String? from, String? to, DateTime now) {
  final a = minutesOf(from), b = minutesOf(to);
  if (kind == null || !fastHasHours(kind)) return false;
  if (a == null || b == null || a == b) return false;
  final t = now.hour * 60 + now.minute;
  return a < b ? t >= a && t < b : t >= a || t < b;
}
