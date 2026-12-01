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

/// The choices, in the order the chips show.
const eatingStyles = [
  'no_pork',
  'vegetarian',
  'vegan',
  'halal',
  'kosher',
  'no_seafood',
  'no_red_meat',
];

/// What a food is made of, as far as its name tells.
enum FoodTag { pork, redMeat, poultry, fish, seafood, egg, dairy, unknownMix }

Set<FoodTag> tagsFor(String taco) {
  final n = taco.toLowerCase();
  bool starts(String p) => n.startsWith(p);
  if (starts('porco')) return {FoodTag.pork};
  if (starts('carne, bovina')) return {FoodTag.redMeat};
  if (starts('frango')) return {FoodTag.poultry};
  if (starts('merluza') ||
      starts('pescada') ||
      starts('sardinha') ||
      starts('corvina')) {
    return {FoodTag.fish};
  }
  if (starts('camarão') || starts('caranguejo') || starts('lula')) {
    return {FoodTag.seafood};
  }
  if (starts('omelete')) return {FoodTag.egg, FoodTag.dairy};
  if (starts('ovo')) return {FoodTag.egg};
  if (starts('leite') ||
      starts('queijo') ||
      starts('iogurte') ||
      starts('manteiga')) {
    return {FoodTag.dairy};
  }
  if (starts('tapioca, com manteiga')) return {FoodTag.dairy};
  if (starts('pão, de queijo')) return {FoodTag.dairy, FoodTag.unknownMix};
  if (starts('bolo') || starts('pão') || starts('cocada')) {
    return {FoodTag.unknownMix};
  }
  return const {};
}

enum Fit { ok, unknown, conflict }

/// How a food fits one choice.
Fit fitFor(String style, Set<FoodTag> tags) {
  bool has(FoodTag t) => tags.contains(t);
  final meat =
      has(FoodTag.pork) || has(FoodTag.redMeat) || has(FoodTag.poultry);
  final animal = meat || has(FoodTag.fish) || has(FoodTag.seafood);
  return switch (style) {
    'no_pork' => has(FoodTag.pork) ? Fit.conflict : Fit.ok,
    'no_red_meat' =>
      has(FoodTag.pork) || has(FoodTag.redMeat) ? Fit.conflict : Fit.ok,
    'no_seafood' => has(FoodTag.seafood) ? Fit.conflict : Fit.ok,
    'vegetarian' => animal ? Fit.conflict : Fit.ok,
    'vegan' =>
      animal || has(FoodTag.egg) || has(FoodTag.dairy)
          ? Fit.conflict
          : has(FoodTag.unknownMix)
          ? Fit.unknown
          : Fit.ok,
    'halal' =>
      has(FoodTag.pork)
          ? Fit.conflict
          : has(FoodTag.redMeat) || has(FoodTag.poultry)
          ? Fit.unknown
          : Fit.ok,
    'kosher' =>
      has(FoodTag.pork) || has(FoodTag.seafood)
          ? Fit.conflict
          : meat || has(FoodTag.fish) || has(FoodTag.unknownMix)
          ? Fit.unknown
          : Fit.ok,
    _ => Fit.ok,
  };
}

/// The worst fit of a food across the person's choices, with the choice
/// that caused it; null when everything fits.
(Fit, String)? worstFit(Set<String> styles, String taco) {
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
  if (kind == null || a == null || b == null || a == b) return false;
  final t = now.hour * 60 + now.minute;
  return a < b ? t >= a && t < b : t >= a || t < b;
}
