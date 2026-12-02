import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/features/nutrition/data/food_photo_index.dart';
import 'package:trainforge/features/nutrition/presentation/food_thumb.dart';

void main() {
  final credits = [
    for (final e
        in jsonDecode(
              File('assets/food_photos/credits.json').readAsStringSync(),
            )
            as List)
      Map<String, dynamic>.from(e as Map),
  ];

  test('every photo exists, is small and is credited with a free license', () {
    final byFile = {for (final c in credits) c['file']: c};
    for (final MapEntry(key: food, value: file) in foodPhotoFiles.entries) {
      final f = File('assets/food_photos/$file');
      expect(f.existsSync(), isTrue, reason: file);
      expect(f.lengthSync(), lessThan(40000), reason: file);
      final c = byFile[file];
      expect(c, isNotNull, reason: '$food has no credit');
      final license = (c!['license'] as String).toLowerCase();
      expect(license.contains('sa'), isFalse, reason: '$food: $license');
      expect(license.contains('gfdl'), isFalse, reason: '$food: $license');
      expect(c['page'], startsWith('https://commons.wikimedia.org/'));
    }
    expect(credits.length, foodPhotoFiles.length);
  });

  test('a TACO name finds its photo by the start of the name only', () {
    final name = foodPhotoFiles.keys.first;
    expect(foodPhotoAsset('$name, cozido'), isNotNull);
    expect(foodPhotoAsset('$name, cozido', sourceId: 'AL-USDA-FNDDS'), isNull);
    expect(foodPhotoAsset('Nada parecido, cru'), isNull);
  });
}
