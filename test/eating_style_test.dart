import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/features/nutrition/domain/eating_style.dart';

void main() {
  test('a food is marked only by what its TACO name tells', () {
    expect(worstFit({'no_pork'}, 'Porco, pernil, assado'), (
      Fit.conflict,
      'no_pork',
    ));
    expect(worstFit({'no_pork'}, 'Frango, coxa, com pele, assada'), isNull);
    expect(worstFit({'vegetarian'}, 'Merluza, filé, assado')!.$1, Fit.conflict);
    expect(worstFit({'vegan'}, 'Leite, de vaca, integral')!.$1, Fit.conflict);
    // A cake's recipe is not in its name: no information, never "fits".
    expect(worstFit({'vegan'}, 'Bolo, pronto, milho')!.$1, Fit.unknown);
    // Halal depends on slaughter, which no item records.
    expect(
      worstFit({'halal'}, 'Carne, bovina, acém, moído, cozido')!.$1,
      Fit.unknown,
    );
    expect(worstFit({'halal'}, 'Arroz, tipo 1, cozido'), isNull);
    // With several choices the worst one is shown.
    expect(
      worstFit({'halal', 'vegan'}, 'Porco, pernil, assado')!.$1,
      Fit.conflict,
    );
  });

  test('fasting follows the person\'s own hours, across midnight too', () {
    final noon = DateTime(2026, 12, 1, 12);
    expect(fastingAt('ramadan', '04:40', '18:00', noon), isTrue);
    expect(
      fastingAt('ramadan', '04:40', '18:00', DateTime(2026, 12, 1, 19)),
      isFalse,
    );
    expect(
      fastingAt('own', '20:00', '08:00', DateTime(2026, 12, 1, 23)),
      isTrue,
    );
    expect(fastingAt('own', '20:00', '08:00', noon), isFalse);
    expect(fastingAt(null, '04:40', '18:00', noon), isFalse);
    expect(fastingAt('own', '25:00', '08:00', noon), isFalse);
  });
}
