/// What the person wants from food, and the starting point the app suggests
/// for it. Every number comes from a public reference named below; the
/// person can change the goal at any time. Not a prescription: pregnancy,
/// people under 18 and anyone with a health condition are told to agree
/// their targets with a professional.
///
/// Sources:
/// * Protein, g/kg/day: International Society of Sports Nutrition position
///   stand "Protein and exercise" (Jäger et al., 2017,
///   doi:10.1186/s12970-017-0177-8): 1.4–2.0 for people who exercise;
///   higher during an energy deficit to keep lean mass. General adults:
///   1.2, the lower end of the 1.2–1.6 g/kg/day in the Dietary Guidelines
///   for Americans 2025–2030 (USDA/HHS, January 2026), which replaced the
///   0.8 g/kg Recommended Dietary Allowance (IOM 2005) as the newest
///   general-population reference.
/// * Meals a day: ISSN "Nutrient timing" (Kerksick et al., 2017,
///   doi:10.1186/s12970-017-0189-4): protein spread evenly every 3–4 h
///   (4 meals in a waking day); more meals mainly help appetite, so the
///   goals that need more food get 5.
/// * Water to drink: EFSA dietary reference values for water (2010,
///   doi:10.2903/j.efsa.2010.1459): total water 2.0 L/day women, 2.5 L/day
///   men, about 20% of it from food, so 1.6 L and 2.0 L to drink. The
///   person picks the table by their body today (the reference body, never
///   their gender); "Não sei" uses the midpoint, 1.8 L (an app rule).
enum FoodGoal {
  /// Lose fat while keeping muscle.
  loseFat('perder', meals: 4, proteinPerKg: 2.0, tipSource: 'source_protein'),

  /// Keep the current weight.
  maintain('manter', meals: 4, proteinPerKg: 1.4, tipSource: 'source_timing'),

  /// Gain muscle mass.
  gainMuscle('ganhar', meals: 5, proteinPerKg: 1.6, tipSource: 'source_timing'),

  /// Lose fat and gain muscle at the same time.
  recomposition(
    'recompor',
    meals: 4,
    proteinPerKg: 2.0,
    tipSource: 'source_protein',
  ),

  /// Train or play sport better.
  performance(
    'desempenho',
    meals: 5,
    proteinPerKg: 1.6,
    tipSource: 'source_timing',
  ),

  /// Eat better, no body change in mind.
  eatBetter('saude', meals: 4, proteinPerKg: 1.2, tipSource: 'source_dga');

  final String id;
  final int meals;
  final double proteinPerKg;

  /// The reference behind the goal's tip on the picker (`goalTip_<id>`):
  /// the `use` key of one of [foodGoalSources].
  final String tipSource;
  const FoodGoal(
    this.id, {
    required this.meals,
    required this.proteinPerKg,
    required this.tipSource,
  });

  static FoodGoal? fromId(String? id) {
    for (final goal in values) {
      if (goal.id == id) return goal;
    }
    return null;
  }

  /// Daily protein in grams, or null without a weight.
  int? proteinGrams(int? weightKg) =>
      weightKg == null ? null : (weightKg * proteinPerKg).round();

  /// Water to drink a day, in ml (see EFSA above).
  static int waterMl(String? reference) => switch (reference) {
    'female' => 1600,
    'male' => 2000,
    _ => 1800,
  };
}

/// A published reference behind a number the food page suggests. Shown in
/// "Fontes e transparência" so every value can be traced to its source.
class FoodReferenceSource {
  /// Citation as published (kept in its original language).
  final String citation;
  final String doi;

  /// Key of the label that says what the app takes from it.
  final String use;

  /// Address when the reference has no DOI.
  final String? link;
  const FoodReferenceSource(this.citation, this.doi, this.use, {this.link});
  String get url => link ?? 'https://doi.org/$doi';
  String get shown => doi.isEmpty ? url : 'DOI $doi';
}

const foodGoalSources = [
  FoodReferenceSource(
    'Jäger R, Kerksick CM, Campbell BI, et al. International Society of '
        'Sports Nutrition Position Stand: protein and exercise. Journal of '
        'the International Society of Sports Nutrition. 2017;14:20.',
    '10.1186/s12970-017-0177-8',
    'source_protein',
  ),
  FoodReferenceSource(
    'U.S. Department of Agriculture and U.S. Department of Health and Human '
        'Services. Dietary Guidelines for Americans, 2025–2030. Washington, '
        'DC; January 2026.',
    '',
    'source_dga',
    link: 'https://www.dietaryguidelines.gov/',
  ),
  FoodReferenceSource(
    'Kerksick CM, Arent S, Schoenfeld BJ, et al. International Society of '
        'Sports Nutrition position stand: nutrient timing. Journal of the '
        'International Society of Sports Nutrition. 2017;14:33.',
    '10.1186/s12970-017-0189-4',
    'source_timing',
  ),
  FoodReferenceSource(
    'EFSA Panel on Dietetic Products, Nutrition, and Allergies (NDA). '
        'Scientific Opinion on Dietary Reference Values for water. EFSA '
        'Journal. 2010;8(3):1459.',
    '10.2903/j.efsa.2010.1459',
    'source_water',
  ),
];

/// Behind the meal plans of "Refeições de hoje": the examples and the
/// food values.
const mealPlanSources = [
  FoodReferenceSource(
    'Brasil. Ministério da Saúde. Guia alimentar para a população '
        'brasileira. 2. ed. Brasília: Ministério da Saúde; 2014.',
    '',
    'source_guia',
    link:
        'https://bvsms.saude.gov.br/bvs/publicacoes/guia_alimentar_populacao_brasileira_2ed.pdf',
  ),
  FoodReferenceSource(
    'Núcleo de Estudos e Pesquisas em Alimentação (NEPA/UNICAMP). Tabela '
        'brasileira de composição de alimentos (TACO). 4. ed. rev. e ampl. '
        'Campinas: NEPA-UNICAMP; 2011.',
    '',
    'source_taco',
    link:
        'https://www.nepa.unicamp.br/arquivo/uploads/taco-4a-edicao/taco-4a-edicao-2/',
  ),
];

/// Behind the BMI bands on the body page (and the day's energy).
const bodySources = [
  FoodReferenceSource(
    'National Academies of Sciences, Engineering, and Medicine. Dietary '
        'Reference Intakes for Energy. Washington, DC: The National Academies '
        'Press; 2023. Table S-3.',
    '10.17226/26818',
    'source_energy',
  ),
  FoodReferenceSource(
    'Brasil. Portaria Interministerial nº 5, de 30 de novembro de 1999 '
        '(Programa de Alimentação do Trabalhador), art. 5º, § 3º, com redação '
        'da Portaria Interministerial nº 66, de 25 de agosto de 2006.',
    '',
    'source_mealSplit',
    link:
        'https://www.gov.br/trabalho-e-emprego/pt-br/servicos/empregador/programa-de-alimentacao-do-trabalhador-pat/arquivos-legislacao/portarias-interministeriais/pat_portaria_interministerial_05_1999_atualizada.pdf',
  ),
  FoodReferenceSource(
    'World Health Organization. Obesity: preventing and managing the global '
        'epidemic. Report of a WHO consultation. WHO Technical Report Series '
        '894. Geneva: World Health Organization; 2000.',
    '',
    'source_bmi',
    link: 'https://iris.who.int/handle/10665/42330',
  ),
  FoodReferenceSource(
    'Rubino F, Cummings DE, Eckel RH, et al. Definition and diagnostic '
        'criteria of clinical obesity. The Lancet Diabetes & Endocrinology. '
        '2025;13(3):221–262.',
    '10.1016/S2213-8587(24)00316-4',
    'source_bmiScreening',
  ),
  FoodReferenceSource(
    'National Institute for Health and Care Excellence. Overweight and '
        'obesity management (NG246): identifying and assessing overweight, '
        'obesity and central adiposity. London: NICE; 2025.',
    '',
    'source_whtr',
    link: 'https://www.nice.org.uk/guidance/ng246',
  ),
  FoodReferenceSource(
    'World Health Organization. Waist circumference and waist–hip ratio: '
        'report of a WHO expert consultation, Geneva, 8–11 December 2008. '
        'Geneva: WHO; 2011.',
    '',
    'source_whr',
    link: 'https://iris.who.int/handle/10665/44583',
  ),
  FoodReferenceSource(
    'Stewart A, Marfell-Jones M, Olds T, de Ridder H. International '
        'Standards for Anthropometric Assessment. International Society for '
        'the Advancement of Kinanthropometry (ISAK); 2011.',
    '',
    'source_isak',
    link: 'https://www.isak.global/',
  ),
  FoodReferenceSource(
    'Hodgdon JA, Beckett MB. Prediction of percent body fat for U.S. Navy '
        'men (Report 84-11) and women (Report 84-29) from body '
        'circumferences and height. San Diego: Naval Health Research '
        'Center; 1984.',
    '',
    'source_navy',
    link: 'https://apps.dtic.mil/sti/tr/pdf/ADA143890.pdf',
  ),
  FoodReferenceSource(
    'WHO Expert Consultation. Appropriate body-mass index for Asian '
        'populations and its implications for policy and intervention '
        'strategies. The Lancet. 2004;363(9403):157–163.',
    '',
    'source_bmiAsian',
    link: 'https://pubmed.ncbi.nlm.nih.gov/14726171/',
  ),
];
