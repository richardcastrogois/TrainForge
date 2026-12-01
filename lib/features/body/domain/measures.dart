/// Body circumferences over time.
///
/// Sources (also listed in Fontes e transparência):
/// * Where to place the tape: International Society for the Advancement of
///   Kinanthropometry (ISAK), International Standards for Anthropometric
///   Assessment (neck, chest, arm relaxed and flexed, hip/gluteal, thigh
///   1 cm below the gluteal fold, calf at its largest girth; right side).
/// * Waist: midway between the lowest rib and the top of the hip bone,
///   after breathing out normally (NICE NG246, 2025; WHO expert
///   consultation on waist circumference and waist–hip ratio, 2008).
/// * Waist-to-height ratio bands, for adults and any sex (NICE NG246, 2025):
///   under 0.5 healthy, 0.5–0.59 increased, 0.6 or more high.
/// * Waist-to-hip ratio: substantially increased risk from 0.90 with the
///   male reference body and 0.85 with the female one (WHO, 2008).
/// * The other sites have no official band: the app shows only how they
///   change.
library;

/// Where the tape goes, top to bottom. [basic] are the two with official
/// bands; the full set follows the ISAK restricted profile's girths.
enum MeasureSite {
  neck,
  chest,
  arm,
  armFlexed,
  waist,
  hip,
  thigh,
  calf;

  static const basic = [waist, hip];

  /// The flexed arm is not asked any more (people could not tell it from
  /// the relaxed one); records that have it still show it.
  static const full = [neck, chest, arm, waist, hip, thigh, calf];
}

/// One day of measurements, in centimetres with one decimal.
class Measurement {
  final DateTime day;
  final Map<MeasureSite, double> cm;
  const Measurement(this.day, this.cm);

  static const minCm = 10.0, maxCm = 250.0;

  Map<String, Object> toJson() => {
    'd': _date(day),
    'm': {for (final e in cm.entries) e.key.name: (e.value * 10).round()},
  };

  /// Null when nothing valid is left.
  static Measurement? fromJson(Object? j) {
    if (j is! Map) return null;
    final day = DateTime.tryParse('${j['d']}');
    final values = j['m'];
    if (day == null || values is! Map) return null;
    final cm = <MeasureSite, double>{};
    for (final site in MeasureSite.values) {
      final tenths = values[site.name];
      if (tenths is! int) continue;
      final value = tenths / 10;
      if (value >= minCm && value <= maxCm) cm[site] = value;
    }
    if (cm.isEmpty) return null;
    return Measurement(DateTime(day.year, day.month, day.day), cm);
  }
}

String _date(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Adds a day of measurements: the same day is merged (new values win),
/// oldest first, at most [limit].
List<Measurement> addMeasurement(
  List<Measurement> all,
  Measurement entry, {
  int limit = 520,
}) {
  final day = DateTime(entry.day.year, entry.day.month, entry.day.day);
  final same = all.where((m) => _date(m.day) == _date(day));
  final merged = {for (final m in same) ...m.cm, ...entry.cm};
  final list = [
    for (final m in all)
      if (_date(m.day) != _date(day)) m,
    Measurement(day, merged),
  ]..sort((a, b) => a.day.compareTo(b.day));
  return list.length > limit ? list.sublist(list.length - limit) : list;
}

/// Replaces the values of that day (an edit from the history); nothing
/// left removes the day.
List<Measurement> replaceMeasurement(List<Measurement> all, Measurement entry) {
  final day = DateTime(entry.day.year, entry.day.month, entry.day.day);
  return [
    for (final m in all)
      if (_date(m.day) != _date(day)) m,
    if (entry.cm.isNotEmpty) Measurement(day, entry.cm),
  ]..sort((a, b) => a.day.compareTo(b.day));
}

/// The latest value of each site (sites are measured on different days).
Map<MeasureSite, (DateTime, double)> latestMeasures(List<Measurement> all) {
  final latest = <MeasureSite, (DateTime, double)>{};
  for (final m in all) {
    for (final e in m.cm.entries) {
      latest[e.key] = (m.day, e.value);
    }
  }
  return latest;
}

/// The value of [site] on the last day on or before [day], if any.
double? measureOn(List<Measurement> all, MeasureSite site, DateTime day) {
  double? value;
  for (final m in all) {
    if (m.day.isAfter(day)) break;
    value = m.cm[site] ?? value;
  }
  return value;
}

/// After 7 days without measuring, Corpo suggests a new measurement (an
/// app rule, like the weigh-in). Nothing is suggested before the first one.
bool measureDue(List<Measurement> all, DateTime now) {
  if (all.isEmpty) return false;
  final today = DateTime(now.year, now.month, now.day);
  return today.difference(all.last.day).inDays >= 7;
}

/// Waist-to-height bands (NICE NG246, 2025).
enum WaistHeightBand {
  healthy,
  increased,
  high;

  static WaistHeightBand of(double ratio) => ratio < .5
      ? healthy
      : ratio < .6
      ? increased
      : high;
}

double? waistToHeight(double? waistCm, int? heightCm) =>
    waistCm == null || heightCm == null || heightCm <= 0
    ? null
    : waistCm / heightCm;

double? waistToHip(double? waistCm, double? hipCm) =>
    waistCm == null || hipCm == null || hipCm <= 0 ? null : waistCm / hipCm;

/// WHO 2008 cut-off for the reference body the person picked ('male' or
/// 'female'); null without one.
double? waistHipCutoff(String? reference) => switch (reference) {
  'male' => .90,
  'female' => .85,
  _ => null,
};
