import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:trainforge/features/nutrition/domain/energy.dart';
import 'package:trainforge/features/body/domain/body.dart';
import 'package:trainforge/features/body/domain/measures.dart';
import 'package:trainforge/features/nutrition/domain/eating_style.dart';
import 'package:trainforge/features/nutrition/domain/regional_foods.dart';

/// First-use answers that prepare the app. Every answer is optional and can be
/// changed later. Kept encrypted on this device only (never sent to the API).
/// Body measurements are asked only when the account granted health data.
class OnboardingProfile {
  /// 'woman', 'man', 'nonbinary', 'other' or 'undisclosed'. Asked by
  /// earlier versions; no calculation uses it.
  final String? gender;

  /// How the app calls the person, and their pronouns ([pronounSets]).
  final String? nickname, pronouns;
  final int? heightCm, weightKg;

  /// Training places from the workout library: casa, praca, academia, pausa.
  final Set<String> places;

  /// How confident the person feels: sentado, iniciante, intermediario, avancado.
  final String? confidence;
  final DateTime? completedAt;

  /// Food goal id (`FoodGoal.id`), chosen on the food page.
  final String? foodGoal;

  /// How much the person's own bottle holds, in ml ("+ Garrafa").
  final int? bottleMl;

  /// Weigh-ins, oldest first (only with health data granted).
  final List<WeighIn> weighIns;

  /// Suggest a weigh-in after 7 days without one (on by default).
  final bool weighReminder;

  /// Body circumferences, oldest first (only with health data granted).
  final List<Measurement> measures;

  /// The table the person picked for the calculations that depend on a
  /// body ('female' or 'male'; 'neutral' for "Não sei"); never taken from
  /// gender. Also draws the silhouette in Medidas.
  final String? bodyReference;

  /// Measure every site (true) or only waist and hip.
  final bool measureFull;

  /// Suggest a measurement after 7 days without one (on by default).
  final bool measureReminder;

  /// Origin for the BMI bands (see `bmiOrigins`); optional, never inferred.
  final String? origin;

  /// "Seu jeito de comer" (see `eatingStyles`); marks the meal plans only.
  final Set<String> eatingStyle;

  /// Fasting: kind (`fastKinds`) and the person's own hours ("HH:mm").
  final String? fastKind, fastFrom, fastTo;

  /// The answers to "Você faz jejum?" and "Tem algo que você não come?":
  /// null until answered, so a "no" is kept and the card folds to a line.
  final bool? fasts, restricts;

  /// For the day's energy (NASEM 2023): birth year (age in the equation)
  /// and the activity level (`activityLevels`). Health data only.
  final int? birthYear;
  final String? activity;

  /// How the day's energy is split between meals (`splitPresets` or
  /// 'custom'), and the custom percentages by meal kind.
  final String? mealSplit;
  final Map<String, int> mealPercents;

  /// "Alimentos que eu evito": TACO names the person marked, for any
  /// reason they keep to themselves (a quizila, an allergy, taste).
  final Set<String> avoidFoods;

  /// "Comidas de casa": Brazilian regions (`brRegions`) whose foods come
  /// first in the swaps. Chosen by the person, never inferred.
  final Set<String> homeRegions;

  /// Outside Brazilian Portuguese: the food pack (`foodPacks`) the person
  /// would like, chosen by them, never inferred from language or place.
  final String? foodPack;

  /// Who appears in the body examples (`figureBodies`, `figureHairs`,
  /// `figureAges`, `figureLegs`, tone 0–9 of the Monk scale). Only the
  /// drawings change.
  final String? figureBody, figureHair, figureAge, figureLeg;
  final int? figureTone;

  const OnboardingProfile({
    this.gender,
    this.nickname,
    this.pronouns,
    this.heightCm,
    this.weightKg,
    this.places = const {},
    this.confidence,
    this.completedAt,
    this.foodGoal,
    this.bottleMl,
    this.weighIns = const [],
    this.weighReminder = true,
    this.measures = const [],
    this.bodyReference,
    this.measureFull = false,
    this.measureReminder = true,
    this.origin,
    this.eatingStyle = const {},
    this.fastKind,
    this.fastFrom,
    this.fastTo,
    this.fasts,
    this.restricts,
    this.birthYear,
    this.activity,
    this.mealSplit,
    this.mealPercents = const {},
    this.avoidFoods = const {},
    this.homeRegions = const {},
    this.foodPack,
    this.figureBody,
    this.figureHair,
    this.figureAge,
    this.figureLeg,
    this.figureTone,
  });

  static const figureBodies = ['flat', 'bust'];
  static const figureHairs = ['curto', 'medio', 'longo', 'cacheado', 'sem'];
  static const figureAges = ['jovem', 'adulta', 'idosa'];
  static const figureLegs = ['duas', 'protese'];

  /// The regional packs planned in docs/planejamento/melhoria-pacotes-regionais.md.
  static const foodPacks = ['europe', 'usa', 'latam', 'asia', 'africa'];
  static const avoidMax = 60;

  /// "Você faz jejum?": a kind already chosen counts as yes.
  bool? get fastAnswer => fastKind != null ? true : fasts;

  /// "Tem algo que você não come?": a style already marked counts as yes.
  bool? get restrictAnswer => eatingStyle.isNotEmpty ? true : restricts;

  static const bodyReferences = ['female', 'male'];

  static const genders = ['woman', 'man', 'nonbinary', 'other', 'undisclosed'];
  static const pronounSets = ['ela', 'ele', 'elu', 'nome'];
  static const nicknameMax = 40;
  static const foodGoals = [
    'perder',
    'manter',
    'ganhar',
    'recompor',
    'desempenho',
    'saude',
  ];

  /// Bottle sizes accepted on "Quanto cabe na sua garrafa?".
  static const bottleMin = 100, bottleMax = 3000;
  static const placeIds = ['casa', 'praca', 'academia', 'pausa'];
  static const confidences = [
    'sentado',
    'iniciante',
    'intermediario',
    'avancado',
  ];

  bool get completed => completedAt != null;

  /// Library cell for a place: "pausa" has only seated and standing breaks.
  String cellFor(String place) {
    final level = confidence ?? 'iniciante';
    if (place == 'pausa') {
      return level == 'sentado' ? 'pausa-sentado' : 'pausa-em-pe';
    }
    if (level == 'sentado') {
      return place == 'casa' ? 'casa-sentado' : '$place-iniciante';
    }
    return '$place-$level';
  }

  OnboardingProfile copyWith({
    String? gender,
    String? nickname,
    String? pronouns,

    /// Forgets the answers of "Sobre você" (name, pronouns, body table,
    /// origin, how you eat and fasting).
    bool clearAbout = false,
    int? heightCm,
    int? weightKg,
    Set<String>? places,
    String? confidence,
    DateTime? completedAt,
    String? foodGoal,
    int? bottleMl,
    List<WeighIn>? weighIns,
    bool? weighReminder,
    List<Measurement>? measures,
    String? bodyReference,
    bool? measureFull,
    bool? measureReminder,
    String? origin,
    Set<String>? eatingStyle,
    String? fastKind,
    String? fastFrom,
    String? fastTo,
    bool clearFast = false,
    bool? fasts,
    bool? restricts,

    /// Back to "not answered" (the question shows again).
    bool clearFasts = false,
    bool clearRestricts = false,
    int? birthYear,
    String? activity,
    String? mealSplit,
    Map<String, int>? mealPercents,
    Set<String>? avoidFoods,
    Set<String>? homeRegions,
    String? foodPack,
    String? figureBody,
    String? figureHair,
    String? figureAge,
    String? figureLeg,
    int? figureTone,
    bool clearHeight = false,
    bool clearWeight = false,
  }) => OnboardingProfile(
    gender: gender ?? this.gender,
    nickname: clearAbout ? null : nickname ?? this.nickname,
    pronouns: clearAbout ? null : pronouns ?? this.pronouns,
    heightCm: clearHeight ? null : heightCm ?? this.heightCm,
    weightKg: clearWeight ? null : weightKg ?? this.weightKg,
    places: places ?? this.places,
    confidence: confidence ?? this.confidence,
    completedAt: completedAt ?? this.completedAt,
    foodGoal: foodGoal ?? this.foodGoal,
    bottleMl: bottleMl ?? this.bottleMl,
    weighIns: weighIns ?? this.weighIns,
    weighReminder: weighReminder ?? this.weighReminder,
    measures: measures ?? this.measures,
    bodyReference: clearAbout ? null : bodyReference ?? this.bodyReference,
    measureFull: measureFull ?? this.measureFull,
    measureReminder: measureReminder ?? this.measureReminder,
    origin: clearAbout ? null : origin ?? this.origin,
    eatingStyle: clearAbout ? const {} : eatingStyle ?? this.eatingStyle,
    fastKind: clearFast || clearAbout ? null : fastKind ?? this.fastKind,
    fastFrom: clearAbout ? null : fastFrom ?? this.fastFrom,
    fastTo: clearAbout ? null : fastTo ?? this.fastTo,
    fasts: clearAbout || clearFasts ? null : fasts ?? this.fasts,
    restricts: clearAbout || clearRestricts
        ? null
        : restricts ?? this.restricts,
    birthYear: clearAbout ? null : birthYear ?? this.birthYear,
    activity: clearAbout ? null : activity ?? this.activity,
    mealSplit: clearAbout ? null : mealSplit ?? this.mealSplit,
    mealPercents: clearAbout ? const {} : mealPercents ?? this.mealPercents,
    avoidFoods: clearAbout ? const {} : avoidFoods ?? this.avoidFoods,
    homeRegions: clearAbout ? const {} : homeRegions ?? this.homeRegions,
    figureBody: clearAbout ? null : figureBody ?? this.figureBody,
    figureHair: clearAbout ? null : figureHair ?? this.figureHair,
    foodPack: clearAbout ? null : foodPack ?? this.foodPack,
    figureAge: clearAbout ? null : figureAge ?? this.figureAge,
    figureLeg: clearAbout ? null : figureLeg ?? this.figureLeg,
    figureTone: clearAbout ? null : figureTone ?? this.figureTone,
  );

  Map<String, dynamic> toJson() => {
    'v': 1,
    if (gender != null) 'gender': gender,
    if (nickname != null) 'nickname': nickname,
    if (pronouns != null) 'pronouns': pronouns,
    if (heightCm != null) 'heightCm': heightCm,
    if (weightKg != null) 'weightKg': weightKg,
    'places': places.toList()..sort(),
    if (confidence != null) 'confidence': confidence,
    if (completedAt != null)
      'completedAt': completedAt!.toUtc().toIso8601String(),
    if (foodGoal != null) 'foodGoal': foodGoal,
    if (bottleMl != null) 'bottleMl': bottleMl,
    if (weighIns.isNotEmpty) 'weighIns': [for (final w in weighIns) w.toJson()],
    if (!weighReminder) 'weighReminder': false,
    if (measures.isNotEmpty) 'measures': [for (final m in measures) m.toJson()],
    if (bodyReference != null) 'bodyReference': bodyReference,
    if (measureFull) 'measureFull': true,
    if (!measureReminder) 'measureReminder': false,
    if (origin != null) 'origin': origin,
    if (eatingStyle.isNotEmpty) 'eatingStyle': eatingStyle.toList()..sort(),
    if (fastKind != null) 'fastKind': fastKind,
    if (fastFrom != null) 'fastFrom': fastFrom,
    if (fastTo != null) 'fastTo': fastTo,
    if (fasts != null) 'fasts': fasts,
    if (restricts != null) 'restricts': restricts,
    if (birthYear != null) 'birthYear': birthYear,
    if (activity != null) 'activity': activity,
    if (mealSplit != null) 'mealSplit': mealSplit,
    if (mealPercents.isNotEmpty) 'mealPercents': mealPercents,
    if (avoidFoods.isNotEmpty) 'avoidFoods': avoidFoods.toList()..sort(),
    if (homeRegions.isNotEmpty) 'homeRegions': homeRegions.toList()..sort(),
    if (figureBody != null) 'figureBody': figureBody,
    if (figureHair != null) 'figureHair': figureHair,
    if (foodPack != null) 'foodPack': foodPack,
    if (figureAge != null) 'figureAge': figureAge,
    if (figureLeg != null) 'figureLeg': figureLeg,
    if (figureTone != null) 'figureTone': figureTone,
  };

  /// Unknown or out-of-range values are dropped instead of trusted.
  factory OnboardingProfile.fromJson(Map<String, dynamic> j) {
    int? range(Object? v, int min, int max) =>
        v is int && v >= min && v <= max ? v : null;
    final gender = j['gender'];
    // Up to 0.5.29, naming a fast saved these hours without asking, and
    // 18:00 is before sunset in much of Brazil: ask for the hours instead.
    final assumedFast =
        j['fastKind'] != 'own' &&
        j['fastFrom'] == '04:40' &&
        j['fastTo'] == '18:00';
    final confidence = j['confidence'];
    return OnboardingProfile(
      gender: genders.contains(gender) ? gender as String : null,
      nickname: () {
        final n = (j['nickname'] as String? ?? '').trim();
        return n.isEmpty || n.runes.length > nicknameMax ? null : n;
      }(),
      pronouns: pronounSets.contains(j['pronouns'])
          ? j['pronouns'] as String
          : null,
      heightCm: range(j['heightCm'], 90, 230),
      weightKg: range(j['weightKg'], 25, 250),
      places: {
        for (final p in j['places'] as List? ?? const [])
          if (placeIds.contains(p)) p as String,
      },
      confidence: confidences.contains(confidence)
          ? confidence as String
          : null,
      completedAt: DateTime.tryParse(j['completedAt'] as String? ?? ''),
      foodGoal: foodGoals.contains(j['foodGoal'])
          ? j['foodGoal'] as String
          : null,
      bottleMl: range(j['bottleMl'], bottleMin, bottleMax),
      weighIns: [
        for (final w in j['weighIns'] as List? ?? const [])
          ?WeighIn.fromJson(w),
      ]..sort((a, b) => a.day.compareTo(b.day)),
      weighReminder: j['weighReminder'] != false,
      measures: [
        for (final m in j['measures'] as List? ?? const [])
          ?Measurement.fromJson(m),
      ]..sort((a, b) => a.day.compareTo(b.day)),
      bodyReference: [...bodyReferences, 'neutral'].contains(j['bodyReference'])
          ? j['bodyReference'] as String
          : null,
      measureFull: j['measureFull'] == true,
      measureReminder: j['measureReminder'] != false,
      origin: bmiOrigins.contains(j['origin']) ? j['origin'] as String : null,
      eatingStyle: {
        for (final s in j['eatingStyle'] as List? ?? const [])
          if (eatingStyles.contains(s)) s as String,
      },
      fastKind: fastKinds.contains(j['fastKind'])
          ? j['fastKind'] as String
          : null,
      fastFrom: assumedFast || minutesOf(j['fastFrom'] as String?) == null
          ? null
          : j['fastFrom'] as String,
      fastTo: assumedFast || minutesOf(j['fastTo'] as String?) == null
          ? null
          : j['fastTo'] as String,
      fasts: j['fasts'] is bool ? j['fasts'] as bool : null,
      restricts: j['restricts'] is bool ? j['restricts'] as bool : null,
      birthYear: range(j['birthYear'], 1900, 2100),
      activity: activityLevels.contains(j['activity'])
          ? j['activity'] as String
          : null,
      mealSplit: [...splitPresets, 'custom'].contains(j['mealSplit'])
          ? j['mealSplit'] as String
          : null,
      mealPercents: {
        for (final e in (j['mealPercents'] as Map? ?? const {}).entries)
          if (e.value is int &&
              (e.value as int) >= 0 &&
              (e.value as int) <= 100)
            e.key as String: e.value as int,
      },
      avoidFoods: {
        for (final f in (j['avoidFoods'] as List? ?? const []).take(avoidMax))
          if (f is String && f.trim().isNotEmpty && f.length <= 180) f,
      },
      homeRegions: {
        for (final r in j['homeRegions'] as List? ?? const [])
          if (brRegions.contains(r)) r as String,
      },
      figureBody: figureBodies.contains(j['figureBody'])
          ? j['figureBody'] as String
          : null,
      figureHair: figureHairs.contains(j['figureHair'])
          ? j['figureHair'] as String
          : null,
      figureAge: figureAges.contains(j['figureAge'])
          ? j['figureAge'] as String
          : null,
      figureLeg: figureLegs.contains(j['figureLeg'])
          ? j['figureLeg'] as String
          : null,
      foodPack: foodPacks.contains(j['foodPack'])
          ? j['foodPack'] as String
          : null,
      figureTone: range(j['figureTone'], 0, 9),
    );
  }
}

abstract interface class OnboardingStore {
  Future<OnboardingProfile?> read(String accountId);
  Future<void> write(String accountId, OnboardingProfile? profile);
}

class SecureOnboardingStore implements OnboardingStore {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
  );
  static const _prefix = 'trainforge.onboarding.v1.';

  @override
  Future<OnboardingProfile?> read(String accountId) async {
    // Unreadable is an error, never "no answers": answering again would
    // write over the weigh-ins and measurements that are still there.
    final raw = await _storage.read(key: _prefix + accountId);
    if (raw == null) return null;
    return OnboardingProfile.fromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
  }

  @override
  Future<void> write(String accountId, OnboardingProfile? profile) =>
      profile == null
      ? _storage.delete(key: _prefix + accountId)
      : _storage.write(
          key: _prefix + accountId,
          value: jsonEncode(profile.toJson()),
        );
}

class MemoryOnboardingStore implements OnboardingStore {
  final Map<String, OnboardingProfile?> values;
  MemoryOnboardingStore([Map<String, OnboardingProfile?>? values])
    : values = values ?? {};
  @override
  Future<OnboardingProfile?> read(String accountId) async => values[accountId];
  @override
  Future<void> write(String accountId, OnboardingProfile? profile) async =>
      values[accountId] = profile;
}

/// Answers per signed-in account, shared by the gate, the home and settings.
class OnboardingController extends ChangeNotifier {
  /// Tests replace the default device store (flutter_test_config.dart).
  static OnboardingStore Function() defaultStore = SecureOnboardingStore.new;

  final OnboardingStore store;
  final Map<String, OnboardingProfile?> _profiles = {};
  final Set<String> _loading = {};
  final Set<String> _unreadable = {};
  final Set<String> _unsaved = {};

  /// The answers exist but could not be read: nothing is written over them.
  bool unreadable(String accountId) => _unreadable.contains(accountId);

  /// The last change is only in memory; saving again tries once more.
  bool unsaved(String accountId) => _unsaved.contains(accountId);
  OnboardingController({OnboardingStore? store})
    : store = store ?? defaultStore();

  bool loaded(String accountId) => _profiles.containsKey(accountId);
  OnboardingProfile? profile(String accountId) => _profiles[accountId];

  Future<void> load(String accountId) async {
    if (loaded(accountId) || !_loading.add(accountId)) return;
    _unreadable.remove(accountId);
    try {
      _profiles[accountId] = await store.read(accountId);
    } catch (_) {
      _unreadable.add(accountId);
    }
    _loading.remove(accountId);
    notifyListeners();
  }

  /// The person chose to go on without the answers of this phone: from here
  /// on, what they answer replaces what could not be read.
  void startOver(String accountId) {
    _unreadable.remove(accountId);
    _profiles[accountId] = null;
    notifyListeners();
  }

  Future<void> save(String accountId, OnboardingProfile profile) async {
    _profiles[accountId] = profile;
    notifyListeners();
    var failed = false;
    try {
      await store.write(accountId, profile);
    } catch (_) {
      failed = true; // said on screen (ProfileSaveNotice)
    }
    if (failed == unsaved(accountId)) return;
    failed ? _unsaved.add(accountId) : _unsaved.remove(accountId);
    notifyListeners();
  }

  /// "Redo the first questions": forget the answers on this device.
  /// "Refazer primeiras perguntas": the questions show again with the
  /// current answers; weigh-ins, measurements and "Sobre você" stay (it
  /// used to erase the whole profile).
  Future<void> reset(String accountId) async {
    final current = _profiles[accountId];
    final again = current == null
        ? null
        : OnboardingProfile.fromJson(current.toJson()..remove('completedAt'));
    _profiles[accountId] = again;
    notifyListeners();
    try {
      await store.write(accountId, again);
    } catch (_) {}
  }
}

/// Gives the home, the workout card and settings access to the answers.
class OnboardingScope extends InheritedNotifier<OnboardingController> {
  final String accountId;
  const OnboardingScope({
    super.key,
    required OnboardingController controller,
    required this.accountId,
    required super.child,
  }) : super(notifier: controller);

  static OnboardingScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OnboardingScope>();

  OnboardingProfile? get profile => notifier!.profile(accountId);

  /// Keeps the food goal with the other answers on this device.
  Future<void> saveFoodGoal(String id) => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(foodGoal: id),
  );

  /// Keeps the size of the person's bottle on this device.
  Future<void> saveBottleMl(int ml) => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(bottleMl: ml),
  );

  /// Records a weigh-in (one per day) and keeps it as the current weight,
  /// so the food goal's protein follows it.
  Future<void> saveWeighIn(WeighIn entry) {
    final current = profile ?? const OnboardingProfile();
    final all = addWeighIn(current.weighIns, entry);
    return notifier!.save(
      accountId,
      current.copyWith(
        weighIns: all,
        weightKg: all.last.kg.round().clamp(25, 250),
      ),
    );
  }

  /// Removes the weigh-in of that day. The latest one left stays the
  /// current weight; with none left, the weight of the first questions
  /// is kept.
  Future<void> deleteWeighIn(DateTime day) {
    final current = profile ?? const OnboardingProfile();
    final all = [
      for (final w in current.weighIns)
        if (!(w.day.year == day.year &&
            w.day.month == day.month &&
            w.day.day == day.day))
          w,
    ];
    return notifier!.save(
      accountId,
      current.copyWith(
        weighIns: all,
        weightKg: all.isEmpty
            ? current.weightKg
            : all.last.kg.round().clamp(25, 250),
      ),
    );
  }

  /// Records a day of circumferences (merged with that day's).
  Future<void> saveMeasurement(Measurement entry) {
    final current = profile ?? const OnboardingProfile();
    return notifier!.save(
      accountId,
      current.copyWith(measures: addMeasurement(current.measures, entry)),
    );
  }

  /// Replaces the measurements of that day (an edit from the history).
  Future<void> replaceMeasurementDay(Measurement entry) {
    final current = profile ?? const OnboardingProfile();
    return notifier!.save(
      accountId,
      current.copyWith(measures: replaceMeasurement(current.measures, entry)),
    );
  }

  /// Removes the measurements of that day.
  Future<void> deleteMeasurement(DateTime day) {
    final current = profile ?? const OnboardingProfile();
    return notifier!.save(
      accountId,
      current.copyWith(
        measures: [
          for (final m in current.measures)
            if (!(m.day.year == day.year &&
                m.day.month == day.month &&
                m.day.day == day.day))
              m,
        ],
      ),
    );
  }

  Future<void> saveBodyReference(String reference) => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(bodyReference: reference),
  );

  Future<void> saveMeasureFull(bool full) => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(measureFull: full),
  );

  Future<void> saveEatingStyle(Set<String> styles) => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(eatingStyle: styles),
  );

  Future<void> saveAvoidFoods(Set<String> foods) => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(
      avoidFoods: foods.take(OnboardingProfile.avoidMax).toSet(),
    ),
  );

  Future<void> saveHomeRegions(Set<String> regions) => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(homeRegions: regions),
  );

  Future<void> saveFoodPack(String pack) => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(foodPack: pack),
  );

  /// Who appears in the body examples; only the drawings change.
  Future<void> saveFigure({
    String? body,
    String? hair,
    String? age,
    String? leg,
    int? tone,
  }) => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(
      figureBody: body,
      figureHair: hair,
      figureAge: age,
      figureLeg: leg,
      figureTone: tone,
    ),
  );

  /// The kind of fasting and, when picked, its hours: never a default hour.
  Future<void> saveFast(String kind, {String? from, String? to}) =>
      notifier!.save(
        accountId,
        (profile ?? const OnboardingProfile()).copyWith(
          fastKind: kind,
          fastFrom: from,
          fastTo: to,
        ),
      );

  Future<void> clearFast() => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(clearFast: true),
  );

  /// How the day is split between the meals.
  Future<void> saveMealSplit(String split, [Map<String, int>? percents]) =>
      notifier!.save(
        accountId,
        (profile ?? const OnboardingProfile()).copyWith(
          mealSplit: split,
          mealPercents: percents,
        ),
      );

  /// Birth year and activity level for the day's energy.
  Future<void> saveEnergy(int birthYear, String activity) => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(
      birthYear: birthYear,
      activity: activity,
    ),
  );

  /// "Você faz jejum?": no also forgets the kind; null asks again.
  Future<void> answerFasts(bool? yes) => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(
      fasts: yes,
      clearFasts: yes == null,
      clearFast: yes != true,
    ),
  );

  /// "Tem algo que você não come?": no also forgets the marks; null asks
  /// again.
  Future<void> answerRestricts(bool? yes) => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(
      restricts: yes,
      clearRestricts: yes == null,
      eatingStyle: yes == true ? null : const {},
    ),
  );

  Future<void> saveIdentity(String? nickname, String? pronouns) {
    final current = profile ?? const OnboardingProfile();
    final name = nickname?.trim() ?? '';
    return notifier!.save(
      accountId,
      OnboardingProfile.fromJson(
        {...current.toJson(), 'nickname': name, 'pronouns': ?pronouns}
          ..removeWhere((k, v) => k == 'pronouns' && pronouns == null),
      ),
    );
  }

  Future<void> clearAbout() => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(clearAbout: true),
  );

  Future<void> saveOrigin(String origin) => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(origin: origin),
  );

  Future<void> saveMeasureReminder(bool on) => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(measureReminder: on),
  );

  Future<void> saveWeighReminder(bool on) => notifier!.save(
    accountId,
    (profile ?? const OnboardingProfile()).copyWith(weighReminder: on),
  );
}
