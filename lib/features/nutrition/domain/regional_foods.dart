/// "Comidas de casa": TACO items (4th ed., 2011) associated with each
/// Brazilian region, so a person who marks a region sees those foods first
/// in the swaps. The grouping follows the regional chapters of *Alimentos
/// Regionais Brasileiros* (Ministério da Saúde, 2nd ed., 2015) and widely
/// known regional dishes; it is a first curated version and should be
/// reviewed item by item against the book before release.
///
/// Only the order changes: nothing is hidden from anyone, and no region is
/// ever inferred from the person's name, language or location.
library;

import 'package:trainforge/features/nutrition/domain/guia_meals.dart';

const brRegions = ['norte', 'nordeste', 'centro_oeste', 'sudeste', 'sul'];

const regionalFoods = <String, List<GuiaFood>>{
  'norte': [
    GuiaFood(GuiaGroup.fruits, 'Açaí, polpa, congelada'),
    GuiaFood(GuiaGroup.fruits, 'Cupuaçu, cru'),
    GuiaFood(GuiaGroup.fruits, 'Tucumã, cru'),
    GuiaFood(GuiaGroup.fruits, 'Abiu, cru'),
    GuiaFood(GuiaGroup.fruits, 'Jambo, cru'),
    GuiaFood(GuiaGroup.roots, 'Pupunha, cozida'),
    GuiaFood(GuiaGroup.roots, 'Farinha, de mandioca, torrada'),
    GuiaFood(GuiaGroup.roots, 'Mandioca, cozida'),
    GuiaFood(GuiaGroup.nuts, 'Castanha-do-Brasil, crua'),
    GuiaFood(GuiaGroup.meatEggs, 'Tucunaré, filé, congelado, cru'),
    GuiaFood(GuiaGroup.meatEggs, 'Tacacá'),
    GuiaFood(GuiaGroup.vegetables, 'Tucupi, com pimenta-de-cheiro'),
  ],
  'nordeste': [
    GuiaFood(GuiaGroup.cereals, 'Cuscuz, de milho, cozido com sal'),
    GuiaFood(GuiaGroup.roots, 'Tapioca, com manteiga'),
    GuiaFood(GuiaGroup.roots, 'Mandioca, cozida'),
    GuiaFood(GuiaGroup.roots, 'Inhame, cru'),
    GuiaFood(GuiaGroup.beans, 'Feijão, fradinho, cozido'),
    GuiaFood(GuiaGroup.beans, 'Baião de dois, arroz e feijão-de-corda'),
    GuiaFood(GuiaGroup.fruits, 'Caju, cru'),
    GuiaFood(GuiaGroup.fruits, 'Cajá, polpa, congelada'),
    GuiaFood(GuiaGroup.fruits, 'Umbu, cru'),
    GuiaFood(GuiaGroup.fruits, 'Ciriguela, crua'),
    GuiaFood(GuiaGroup.fruits, 'Graviola, crua'),
    GuiaFood(GuiaGroup.fruits, 'Pitanga, crua'),
    GuiaFood(GuiaGroup.fruits, 'Jaca, crua'),
    GuiaFood(GuiaGroup.fruits, 'Coco, cru'),
    GuiaFood(GuiaGroup.vegetables, 'Maxixe, cru'),
    GuiaFood(GuiaGroup.vegetables, 'Quibebe'),
    GuiaFood(GuiaGroup.meatEggs, 'Carne, bovina, seca, cozida'),
    GuiaFood(GuiaGroup.meatEggs, 'Acarajé'),
    GuiaFood(GuiaGroup.meatEggs, 'Vatapá'),
  ],
  'centro_oeste': [
    GuiaFood(GuiaGroup.fruits, 'Pequi, cru'),
    GuiaFood(GuiaGroup.fruits, 'Macaúba, crua'),
    GuiaFood(GuiaGroup.vegetables, 'Jurubeba, crua'),
    GuiaFood(GuiaGroup.roots, 'Mandioca, cozida'),
    GuiaFood(GuiaGroup.meatEggs, 'Pintado, grelhado'),
    GuiaFood(GuiaGroup.cereals, 'Pamonha, barra para cozimento, pré-cozida'),
  ],
  'sudeste': [
    GuiaFood(GuiaGroup.cereals, 'Pão, de queijo, assado'),
    GuiaFood(GuiaGroup.cereals, 'Milho, fubá, cru'),
    GuiaFood(GuiaGroup.cereals, 'Curau, milho verde'),
    GuiaFood(GuiaGroup.beans, 'Feijão tropeiro mineiro'),
    GuiaFood(GuiaGroup.beans, 'Virado à paulista'),
    GuiaFood(GuiaGroup.vegetables, 'Couve, manteiga, refogada'),
    GuiaFood(GuiaGroup.vegetables, 'Quiabo, cru'),
    GuiaFood(GuiaGroup.vegetables, 'Jiló, cru'),
    GuiaFood(GuiaGroup.vegetables, 'Taioba, crua'),
    GuiaFood(GuiaGroup.fruits, 'Jabuticaba, crua'),
    GuiaFood(GuiaGroup.milk, 'Queijo, minas, frescal'),
    GuiaFood(GuiaGroup.meatEggs, 'Vaca atolada'),
  ],
  'sul': [
    GuiaFood(GuiaGroup.nuts, 'Pinhão, cozido'),
    GuiaFood(GuiaGroup.cereals, 'Polenta, pré-cozida'),
    GuiaFood(GuiaGroup.drinks, 'Chá, mate, infusão 5%'),
    GuiaFood(GuiaGroup.fruits, 'Uva, Itália, crua'),
    GuiaFood(GuiaGroup.fruits, 'Nêspera, crua'),
    GuiaFood(GuiaGroup.meatEggs, 'Arroz carreteiro'),
    GuiaFood(GuiaGroup.meatEggs, 'Barreado'),
    GuiaFood(GuiaGroup.meatEggs, 'Carne, bovina, charque, cozido'),
  ],
};

/// The person's home foods of one Guia group, in region order, without
/// repeats. Empty when no region is marked.
List<GuiaFood> homeFoodsIn(Set<String> regions, GuiaGroup group) {
  final seen = <String>{};
  return [
    for (final r in brRegions)
      if (regions.contains(r))
        for (final f in regionalFoods[r]!)
          if (f.group == group && seen.add(f.taco)) f,
  ];
}

/// Whether a TACO item is a home food for any of [regions].
bool isHomeFood(Set<String> regions, String taco) =>
    regions.any((r) => regionalFoods[r]!.any((f) => f.taco == taco));
