import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/features/body/domain/measures.dart';
import 'package:trainforge/features/nutrition/domain/eating_style.dart';
import 'package:trainforge/features/nutrition/domain/energy.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';

void main() {
  test('hours saved without asking up to 0.5.29 are asked again', () {
    OnboardingProfile read(String kind, String from, String to) =>
        OnboardingProfile.fromJson({
          'fastKind': kind,
          'fastFrom': from,
          'fastTo': to,
        });
    final assumed = read('ramadan', '04:40', '18:00');
    expect(assumed.fastKind, 'ramadan');
    expect(assumed.fastFrom, isNull);
    expect(assumed.fastTo, isNull);
    // Hours the person picked stay, and so does "my own hours".
    expect(read('ramadan', '04:30', '18:50').fastTo, '18:50');
    expect(read('own', '04:40', '18:00').fastTo, '18:00');
  });

  test('Lent has days, not a daily window', () {
    expect(
      fastingAt('lent', '04:40', '18:00', DateTime(2026, 12, 1, 12)),
      isFalse,
    );
    expect(fastingAt('ramadan', null, null, DateTime(2026, 12, 1)), isFalse);
  });

  test('the standard ranges add up around the day, with 4 or 5 meals', () {
    for (final meals in [4, 5]) {
      final kinds = mealKinds(meals), shares = mealShares(kinds);
      var lo = 0, hi = 0;
      for (final k in kinds) {
        final (a, b) = mealTarget(k, 3010, shares, pat: true);
        lo += a;
        hi += b;
      }
      expect(lo, lessThan(3010), reason: '$meals meals');
      expect(hi, greaterThan(3010), reason: '$meals meals');
      expect((lo + hi) / 2, closeTo(3010, 30), reason: '$meals meals');
    }
  });

  test('a very small waist is never called healthy', () {
    expect(WaistHeightBand.of(.32), WaistHeightBand.below);
    expect(WaistHeightBand.of(.4), WaistHeightBand.healthy);
  });

  test('a food outside TACO says it does not know, never that it fits', () {
    expect(worstFit({'halal'}, 'Hot dog sausage', known: false), (
      Fit.unknown,
      'halal',
    ));
    expect(worstFit(const {}, 'Hot dog sausage', known: false), isNull);
  });

  test('kosher and vegan details the name tells', () {
    expect(worstFit({'kosher'}, 'Pintado, grelhado')!.$1, Fit.conflict);
    expect(worstFit({'kosher'}, 'Estrogonofe de carne')!.$1, Fit.conflict);
    expect(worstFit({'kosher'}, 'Salmão, filé, grelhado')!.$1, Fit.unknown);
    expect(worstFit({'vegan'}, 'Curau, milho verde')!.$1, Fit.unknown);
    expect(worstFit({'vegan'}, 'Mel, de abelha')!.$1, Fit.conflict);
  });
}
