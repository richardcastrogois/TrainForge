import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/features/body/domain/measures.dart';

void main() {
  test('waist-to-height follows the NICE 2025 bands', () {
    expect(WaistHeightBand.of(.49), WaistHeightBand.healthy);
    expect(WaistHeightBand.of(.5), WaistHeightBand.increased);
    expect(WaistHeightBand.of(.59), WaistHeightBand.increased);
    expect(WaistHeightBand.of(.6), WaistHeightBand.high);
    expect(waistToHeight(88, 170)!, closeTo(.5176, .0001));
    expect(waistToHeight(88, null), isNull);
  });

  test('waist-to-hip cut-off comes from the chosen body, never a guess', () {
    expect(waistHipCutoff('male'), .90);
    expect(waistHipCutoff('female'), .85);
    expect(waistHipCutoff(null), isNull);
  });

  test('a day merges its sites and survives a save', () {
    final day = DateTime(2026, 11, 30);
    var all = addMeasurement(
      const [],
      Measurement(day, {MeasureSite.waist: 88}),
    );
    all = addMeasurement(all, Measurement(day, {MeasureSite.hip: 101.4}));
    expect(all, hasLength(1));
    expect(all.single.cm, {MeasureSite.waist: 88, MeasureSite.hip: 101.4});
    final back = Measurement.fromJson(all.single.toJson())!;
    expect(back.cm, all.single.cm);
    expect(
      Measurement.fromJson({
        'd': '2026-11-30',
        'm': {'waist': 5},
      }),
      isNull,
    );
  });

  test('latest value of each site can come from different days', () {
    final all = [
      Measurement(DateTime(2026, 11, 1), {
        MeasureSite.waist: 90,
        MeasureSite.arm: 33,
      }),
      Measurement(DateTime(2026, 11, 29), {MeasureSite.waist: 88}),
    ];
    final latest = latestMeasures(all);
    expect(latest[MeasureSite.waist]!.$2, 88);
    expect(latest[MeasureSite.arm]!.$2, 33);
    expect(measureOn(all, MeasureSite.waist, DateTime(2026, 11, 10)), 90);
  });

  test('an edit replaces the whole day and an empty day disappears', () {
    final day = DateTime(2026, 11, 30);
    final all = [
      Measurement(day, {MeasureSite.waist: 88, MeasureSite.hip: 101}),
    ];
    final edited = replaceMeasurement(
      all,
      Measurement(day, {MeasureSite.waist: 87.5}),
    );
    expect(edited.single.cm, {MeasureSite.waist: 87.5});
    expect(replaceMeasurement(all, Measurement(day, const {})), isEmpty);
  });

  test('a measurement is suggested after 7 days, never before the first', () {
    final all = [
      Measurement(DateTime(2026, 11, 24), {MeasureSite.waist: 88}),
    ];
    expect(measureDue(const [], DateTime(2026, 12, 1)), isFalse);
    expect(measureDue(all, DateTime(2026, 11, 30, 23)), isFalse);
    expect(measureDue(all, DateTime(2026, 12, 1, 7)), isTrue);
  });

  test('estimated body fat follows the U.S. Navy equations', () {
    expect(
      navyBodyFat(reference: 'male', heightCm: 178, neck: 38, abdomen: 90),
      closeTo(20.27, .01),
    );
    expect(
      navyBodyFat(
        reference: 'female',
        heightCm: 165,
        neck: 32,
        waist: 75,
        hip: 100,
      ),
      closeTo(30.24, .01),
    );
    // A missing site, height or body gives no number.
    expect(navyBodyFat(reference: 'male', heightCm: 178, neck: 38), isNull);
    expect(navyBodyFat(reference: null, heightCm: 178, neck: 38), isNull);
  });
}
