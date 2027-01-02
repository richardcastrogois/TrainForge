import 'food_display_names.dart';

const foodNameLocales = {'pt-BR', 'pt-PT', 'en', 'es'};
final _foodNameHash = RegExp(r'^[a-f0-9]{64}$');

class FoodNameCatalog {
  final String locale, version;
  FoodNameCatalog.fromJson(Map<String, dynamic> json)
    : locale = json['locale'] as String,
      version = json['version'] as String {
    if (!foodNameLocales.contains(locale) ||
        !RegExp(r'^(0|[1-9][0-9]{0,18})$').hasMatch(version) ||
        BigInt.parse(version) > BigInt.parse('9223372036854775807')) {
      throw const FormatException('Invalid food name catalog');
    }
  }
}

class ReviewedFoodName {
  final String name,
      locale,
      versionId,
      attribution,
      license,
      licenseUrl,
      reviewEvidence,
      rightsEvidence;
  ReviewedFoodName.fromJson(Map<String, dynamic> json)
    : name = json['name'] as String,
      locale = json['locale'] as String,
      versionId = json['versionId'] as String,
      attribution = json['attribution'] as String,
      license = json['licenseLabel'] as String,
      licenseUrl = json['licenseUrl'] as String,
      reviewEvidence = json['reviewEvidenceSha256'] as String,
      rightsEvidence = json['rightsEvidenceSha256'] as String {
    final uri = Uri.tryParse(licenseUrl);
    if (name.trim().isEmpty ||
        RegExp(
          r'[\u0000-\u001F\u007F-\u009F\u200B-\u200F\u202A-\u202E\u2060-\u206F\uFEFF\uFFFD]',
        ).hasMatch(name) ||
        name.runes.length > 360 ||
        !foodNameLocales.contains(locale) ||
        !_foodNameHash.hasMatch(versionId) ||
        !_foodNameHash.hasMatch(reviewEvidence) ||
        !_foodNameHash.hasMatch(rightsEvidence) ||
        attribution.trim().isEmpty ||
        license.trim().isEmpty ||
        uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw const FormatException('Invalid reviewed food name');
    }
  }
}

class FoodNameCatalogChanged implements Exception {
  const FoodNameCatalogChanged();
}

class FoodSource {
  final String name,
      publisher,
      url,
      license,
      licenseUrl,
      attribution,
      publishedAt,
      changes,
      warranty;
  final List<String> conditions;
  FoodSource.fromJson(Map<String, dynamic> j)
    : name = j['name'] as String,
      publisher = j['publisher'] as String,
      url = j['sourceUrl'] as String,
      license = j['licenseLabel'] as String,
      licenseUrl = j['licenseUrl'] as String,
      attribution = j['attribution'] as String,
      publishedAt = j['publishedAt'] as String,
      changes = j['changes'] as String,
      warranty = j['warrantyNotice'] as String,
      conditions = List<String>.from(j['conditions'] as List);
}

ReviewedFoodName? _reviewedName(Map<String, dynamic> json) {
  if (json['reviewedName'] == null || json['sourceId'] == 'personal') {
    return null;
  }
  if (!RegExp(r'^food:[a-f0-9]{64}$').hasMatch(json['id'] as String) ||
      !_foodNameHash.hasMatch(json['versionId'] as String)) {
    throw const FormatException('Reviewed name identity unavailable');
  }
  return ReviewedFoodName.fromJson(
    Map<String, dynamic>.from(json['reviewedName'] as Map),
  );
}

class FoodReference {
  final String id,
      versionId,
      sourceId,
      sourceFoodId,
      sourceVersion,
      name,
      locale;
  final String? basisQuantity, basisUnit;
  final FoodSource source;
  final ReviewedFoodName? reviewedName;
  final String? brand;
  final List<FoodPortion> portions;
  final List<String> barcodes;
  FoodReference.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      versionId = j['versionId'] as String,
      sourceId = j['sourceId'] as String,
      sourceFoodId = j['sourceFoodId'] as String,
      sourceVersion = j['sourcePublishedVersion'] as String,
      name = j['nameOriginal'] as String,
      locale = j['nameLocale'] as String,
      reviewedName = _reviewedName(j),
      brand = j['brand'] as String?,
      portions = (j['portions'] as List? ?? const [])
          .map((p) => FoodPortion.fromJson(Map<String, dynamic>.from(p as Map)))
          .toList(growable: false),
      barcodes = List<String>.from(j['barcodes'] as List? ?? const []),
      basisQuantity = (j['basis'] as Map)['quantity'] as String?,
      basisUnit = (j['basis'] as Map)['unit'] as String?,
      source = FoodSource.fromJson(
        Map<String, dynamic>.from(j['source'] as Map),
      );

  /// Presentation only; IDs, original name and source composition stay unchanged.
  String displayNameFor(String language) {
    final translated = foodDisplayNames[id];
    final exact =
        translated != null &&
        translated.version == versionId &&
        translated.original == name;
    final display = reviewedName?.locale == language
        ? reviewedName!.name
        : exact
        ? translated.names[language.split('-').first] ?? name
        : name;
    return display.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  String get displayName => name.replaceAll(RegExp(r'\s+'), ' ').trim();
  String get basisLabel => basisQuantity == null || basisUnit == null
      ? 'Base de composição desconhecida'
      : 'Base da fonte: $basisQuantity $basisUnit';
}

/// A documented amount of this exact food/preparation, never a universal spoon.
class FoodPortion {
  final String id, label, quantity, unit, condition, sourceId;
  FoodPortion.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      label = j['label'] as String,
      quantity = j['quantity'] as String,
      unit = j['unit'] as String,
      condition = j['condition'] as String? ?? '',
      sourceId = j['sourceId'] as String? ?? '' {
    if (id.isEmpty ||
        label.isEmpty ||
        !RegExp(r'^[0-9]+(?:\.[0-9]+)?$').hasMatch(quantity) ||
        !RegExp('[1-9]').hasMatch(quantity) ||
        !const {'g', 'ml'}.contains(unit)) {
      throw const FormatException('Invalid documented food portion');
    }
  }
}

/// Labels the packaging declares, as recorded in the public product base.
const foodLabels = ['halal', 'kosher', 'vegan', 'glutenFree'];

abstract interface class LabelledFoodRepository {
  /// Only foods whose packaging declares [label]; one without the label may
  /// still have it, nobody knows.
  Future<FoodPageData> labelledList({
    required String label,
    String q = '',
    String? cursor,
    String? locale,
  });
}

abstract interface class BarcodeFoodRepository {
  Future<List<FoodReference>> barcode(String code);
}

class FoodNutrient {
  final String column, name, state, raw;
  final String? value, upperBound, unit, basisQuantity, basisUnit;
  final Map<String, dynamic>? declared;
  FoodNutrient.fromJson(Map<String, dynamic> j)
    : column = j['sourceColumnKey'] as String,
      name = j['nameOriginal'] as String,
      state = j['state'] as String,
      raw = j['rawText'] as String,
      value = j['value'] as String?,
      upperBound = j['upperBound'] as String?,
      unit = j['unit'] as String?,
      basisQuantity = j['basisQuantity'] as String?,
      basisUnit = j['basisUnit'] as String?,
      declared = j['declaredColumnBasis'] == null
          ? null
          : Map<String, dynamic>.from(j['declaredColumnBasis'] as Map);
  String get displayName => name.replaceAll(RegExp(r'\s+'), ' ').trim();
  String get displayValue {
    final suffix = unit == null ? '' : ' $unit';
    return switch (state) {
      'numeric' => value == null ? 'Valor indisponível' : '$value$suffix',
      'less_than' =>
        upperBound == null
            ? 'Limite indisponível'
            : '< $upperBound$suffix (limite; sem valor exato)',
      'trace' => 'Traço (sem quantidade exata)',
      'missing' => 'Não informado',
      'present_quantity_unknown' => 'Presente; quantidade desconhecida',
      _ => 'Valor original não interpretado: $raw',
    };
  }

  String get basisLabel {
    if (basisQuantity != null && basisUnit != null) {
      return 'Por $basisQuantity $basisUnit';
    }
    final d = declared;
    final original = d == null
        ? ''
        : ' · Coluna declara ${d['quantity']} ${d['unit']} (${d['kind']})';
    return 'Base não confirmada para este valor$original';
  }
}

class FoodDetailData {
  final FoodReference food;
  final List<FoodNutrient> nutrients;
  final String notice;
  final FoodNameCatalog? nameCatalog;
  FoodDetailData.fromJson(Map<String, dynamic> j)
    : food = FoodReference.fromJson(j),
      notice = j['notice'] as String,
      nameCatalog = j['nameCatalog'] == null
          ? null
          : FoodNameCatalog.fromJson(
              Map<String, dynamic>.from(j['nameCatalog'] as Map),
            ),
      nutrients = (j['nutrients'] as List)
          .map(
            (v) => FoodNutrient.fromJson(Map<String, dynamic>.from(v as Map)),
          )
          .toList();
}

class FoodPageData {
  final List<FoodReference> items;
  final String? nextCursor;
  final FoodNameCatalog? nameCatalog;
  FoodPageData.fromJson(Map<String, dynamic> j)
    : items = (j['items'] as List)
          .map(
            (v) => FoodReference.fromJson(Map<String, dynamic>.from(v as Map)),
          )
          .toList(),
      nextCursor = j['nextCursor'] as String?,
      nameCatalog = j['nameCatalog'] == null
          ? null
          : FoodNameCatalog.fromJson(
              Map<String, dynamic>.from(j['nameCatalog'] as Map),
            );
}

class FoodSourceCount {
  final String id, name;
  final int count;
  FoodSourceCount.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      name = j['name'] as String,
      count = j['count'] as int;
}

class FoodFacets {
  final List<FoodSourceCount> sources;
  final int total, unknownBasis;
  final bool unknownBasisKnown;
  FoodFacets.fromJson(Map<String, dynamic> j)
    : sources = (j['sources'] as List)
          .map(
            (v) =>
                FoodSourceCount.fromJson(Map<String, dynamic>.from(v as Map)),
          )
          .toList(),
      total = j['total'] as int,
      unknownBasisKnown = j['unknownBasisCount'] is int,
      unknownBasis = j['unknownBasisCount'] as int? ?? 0;
}

abstract interface class FoodRepository {
  Future<FoodPageData> list({
    String q = '',
    String sourceId = '',
    String? cursor,
  });
  Future<FoodFacets> facets();
  Future<FoodDetailData> detail(FoodReference food);
}

/// Optional capability for the additive Go0.6.0 contract. Legacy adapters can
/// still serve original-only content without accepting extra query parameters.
abstract interface class LocalizedFoodRepository {
  Future<FoodPageData> localizedList({
    required String locale,
    String q = '',
    String sourceId = '',
    String? cursor,
    String? namesVersion,
  });
  Future<FoodDetailData> localizedDetail(
    FoodReference food, {
    required String locale,
  });
}
