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

/// Age from the birth year (it may be one year more before the birthday).
int? ageFrom(int? birthYear, DateTime now) =>
    birthYear == null ? null : now.year - birthYear;
