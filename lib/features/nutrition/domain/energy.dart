/// Energy for the day and a range for each meal, only from published
/// sources:
///
/// * Day: the adult (19 years and over) equations of the National
///   Academies, Dietary Reference Intakes for Energy (2023), Table S-3.
///   For weight-stable adults the estimated requirement equals the total
///   energy expenditure, so the number is the energy to keep the weight.
///   The error shown is the root-mean-square error of Table S-1 (men 339,
///   women 246 kcal/d).
/// * Meals: Programa de Alimentação do Trabalhador, Portaria
///   Interministerial nº 5/1999, art. 5º, § 3º (text of Portaria nº 66/2006):
///   main meals (lunch, dinner, supper) 30–40% of the day, smaller meals
///   (breakfast, snacks) 15–20%.
library;

/// The four physical activity levels of the report (Table 5-4 for 19+).
const activityLevels = ['inactive', 'lowActive', 'active', 'veryActive'];

/// Constant, height (cm) and weight (kg) coefficients; age is apart.
const _men = {
  'inactive': (753.07, 6.50, 14.10),
  'lowActive': (581.47, 8.30, 14.94),
  'active': (1004.82, 6.52, 15.91),
  'veryActive': (-517.88, 15.61, 19.11),
};
const _women = {
  'inactive': (584.90, 5.72, 11.71),
  'lowActive': (575.77, 6.60, 12.14),
  'active': (710.25, 6.54, 12.34),
  'veryActive': (511.83, 9.07, 12.56),
};
const _menAge = 10.83, _womenAge = 7.01;
const _menError = 339, _womenError = 246;

/// Youngest age the adult equations cover.
const adultAge = 19;

class DayEnergy {
  /// kcal per day, rounded to 10.
  final int kcal;

  /// Typical error of the estimate, kcal per day.
  final int error;
  const DayEnergy(this.kcal, this.error);
}

double _eer(bool man, String activity, int age, int heightCm, double kg) {
  final (c, h, w) = (man ? _men : _women)[activity]!;
  return c - (man ? _menAge : _womenAge) * age + h * heightCm + w * kg;
}

int _ten(double v) => (v / 10).round() * 10;

/// The day's energy, or null while anything is missing or under 19.
/// [body] is the body table the person picked ('female' or 'male'); with
/// "Não sei" ('neutral') the middle of the two is used, like the water
/// goal, with the larger error.
DayEnergy? dayEnergy({
  required String? body,
  required int? age,
  required int? heightCm,
  required double? weightKg,
  required String? activity,
}) {
  if (body == null ||
      age == null ||
      heightCm == null ||
      weightKg == null ||
      !activityLevels.contains(activity) ||
      age < adultAge) {
    return null;
  }
  final a = activity!;
  return switch (body) {
    'male' => DayEnergy(
      _ten(_eer(true, a, age, heightCm, weightKg)),
      _menError,
    ),
    'female' => DayEnergy(
      _ten(_eer(false, a, age, heightCm, weightKg)),
      _womenError,
    ),
    _ => DayEnergy(
      _ten(
        (_eer(true, a, age, heightCm, weightKg) +
                _eer(false, a, age, heightCm, weightKg)) /
            2,
      ),
      _menError,
    ),
  };
}

/// The share of the day for one meal (PAT): main meals 30–40%, the
/// smaller ones 15–20%.
(double, double) mealShare(String kind) => switch (kind) {
  'lunch' || 'dinner' || 'supper' => (.30, .40),
  _ => (.15, .20),
};

/// kcal range for one meal, rounded to 10.
(int, int) mealRange(String kind, int dayKcal) {
  final (lo, hi) = mealShare(kind);
  return (_ten(dayKcal * lo), _ten(dayKcal * hi));
}

/// The youngest person the wheel offers (a Google account's minimum age);
/// under [adultAge] the app shows no energy number.
const youngestAge = 13;

/// Age from the birth year (it may be one year more before the birthday).
int? ageFrom(int? birthYear, DateTime now) =>
    birthYear == null ? null : now.year - birthYear;

/// Whether the adult rules (19 and over) apply. Only the birth year is known,
/// so it waits for the year in which the birthday no longer matters.
bool isAdult(int birthYear, DateTime now) => now.year - birthYear > adultAge;

/// The meals of a day plan, in order: 5 meals add a morning snack.
List<String> mealKinds(int meals) => meals >= 5
    ? const ['breakfast', 'morningSnack', 'lunch', 'afternoonSnack', 'dinner']
    : const ['breakfast', 'lunch', 'afternoonSnack', 'dinner'];

/// How the day is split between the meals. 'pat' follows the PAT ranges;
/// the others are the person's own choice (no health source says one is
/// better), and 'custom' keeps the percentages they set with − / +.
const splitPresets = ['pat', 'breakfast', 'lightDinner', 'equal'];

bool _snack(String kind) => kind == 'morningSnack' || kind == 'afternoonSnack';
bool _main(String kind) =>
    kind == 'lunch' || kind == 'dinner' || kind == 'supper';

/// Share of the day per meal, summing to 1.
Map<String, double> mealShares(
  List<String> kinds, {
  String? split,
  Map<String, int>? custom,
}) {
  Map<String, double> norm(Map<String, double> w) {
    final total = w.values.fold<double>(0, (a, b) => a + b);
    return {for (final e in w.entries) e.key: e.value / total};
  }

  final snacks = kinds.where(_snack).length;
  double weight(
    String k,
    double breakfast,
    double lunch,
    double snacksAll,
    double dinner,
  ) {
    if (k == 'breakfast') return breakfast;
    if (k == 'lunch') return lunch;
    if (k == 'dinner' || k == 'supper') return dinner;
    return snacksAll / (snacks == 0 ? 1 : snacks);
  }

  switch (split) {
    case 'custom' when custom != null && kinds.every(custom.containsKey):
      return norm({for (final k in kinds) k: custom[k]!.toDouble()});
    case 'breakfast':
      return norm({for (final k in kinds) k: weight(k, 30, 35, 15, 20)});
    case 'lightDinner':
      return norm({for (final k in kinds) k: weight(k, 20, 40, 20, 20)});
    case 'equal':
      return {for (final k in kinds) k: 1 / kinds.length};
    default:
      // PAT: the middle of each range, scaled so the day adds up.
      return norm({
        for (final k in kinds) k: _main(k) ? (.30 + .40) / 2 : (.15 + .20) / 2,
      });
  }
}

/// Whole percentages for the − / + editor, summing to 100.
Map<String, int> sharePercents(Map<String, double> shares) {
  final out = {for (final e in shares.entries) e.key: (e.value * 100).round()};
  final diff = 100 - out.values.fold<int>(0, (a, b) => a + b);
  if (diff != 0 && out.isNotEmpty) {
    final top = out.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    out[top] = out[top]! + diff;
  }
  return out;
}

/// One step of the − / + editor: [kind] gains (or gives) 5 points, taken
/// from the largest other meal (or given to the smallest); no meal goes
/// under 5%. The total stays 100.
Map<String, int> nudgeShare(Map<String, int> percents, String kind, int sign) {
  const step = 5, floor = 5;
  final out = Map<String, int>.of(percents);
  final others = out.keys.where((k) => k != kind).toList()
    ..sort(
      (a, b) =>
          sign > 0 ? out[b]!.compareTo(out[a]!) : out[a]!.compareTo(out[b]!),
    );
  if (sign > 0) {
    final from = others.where((k) => out[k]! - step >= floor).firstOrNull;
    if (from == null) return percents;
    out[from] = out[from]! - step;
    out[kind] = out[kind]! + step;
  } else {
    if (out[kind]! - step < floor || others.isEmpty) return percents;
    out[kind] = out[kind]! - step;
    out[others.first] = out[others.first]! + step;
  }
  return out;
}

/// kcal for one meal: with the standard split, the reference range scaled
/// so the meals add up to the day (4 or 5 full ranges would pass it); else
/// one number (rounded to 10) from the person's own split.
(int, int) mealTarget(
  String kind,
  int dayKcal,
  Map<String, double> shares, {
  required bool pat,
}) {
  if (pat) {
    final (lo, hi) = mealShare(kind);
    final scale = (shares[kind] ?? 0) / ((lo + hi) / 2);
    return (_ten(dayKcal * lo * scale), _ten(dayKcal * hi * scale));
  }
  final v = _ten(dayKcal * (shares[kind] ?? 0));
  return (v, v);
}
