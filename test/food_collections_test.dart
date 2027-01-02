import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' as hashes;
import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trainforge/features/food_reference/data/catalog_installer.dart';
import 'package:trainforge/features/food_reference/data/local_food_repository.dart';
import 'package:trainforge/features/food_reference/presentation/food_controller.dart';
import 'package:trainforge/features/nutrition/data/nutrition_local_store.dart';
import 'package:trainforge/features/nutrition/data/offline_nutrition_repository.dart';
import 'package:trainforge/features/nutrition/domain/nutrition.dart';

typedef _Food = ({
  String name,
  String code,
  String locale,
  List<String> labels,
});

_Food _food(
  String name,
  String code, {
  String locale = 'und',
  List<String> labels = const [],
}) => (name: name, code: code, locale: locale, labels: labels);

String _sha(String text) => hashes.sha256.convert(utf8.encode(text)).toString();
String _id(_Food f) => 'food:${_sha(f.code)}';

/// The columns the app reads, with FTS5 (the test SQLite has no FTS4).
Future<void> _fill(Database db, List<_Food> foods, {String? version}) async {
  for (final sql in [
    'CREATE TABLE metadata(key TEXT PRIMARY KEY,value TEXT)',
    'CREATE TABLE sources(source_id TEXT PRIMARY KEY,name TEXT,publisher TEXT,url TEXT,license_label TEXT,license_url TEXT,attribution TEXT,version TEXT,conditions_json TEXT)',
    'CREATE TABLE foods(row_key INTEGER PRIMARY KEY,food_id TEXT,version_id TEXT,source_id TEXT,source_food_id TEXT,source_version TEXT,name_original TEXT,name_locale TEXT,basis_quantity TEXT,basis_unit TEXT,preparation TEXT,brand TEXT,search_name TEXT,canonical_nutrients_json TEXT,original_nutrients_json TEXT,portions_json TEXT)',
    'CREATE TABLE nutrient_columns(column_id INTEGER PRIMARY KEY,source_column_key TEXT,source_id TEXT,name_original TEXT,unit TEXT,nutrient_id TEXT,method_id TEXT)',
    'CREATE TABLE barcodes(code TEXT,normalized_code TEXT,food_id TEXT,version_id TEXT)',
    'CREATE TABLE food_labels(label TEXT,food_row_key INTEGER)',
    'CREATE VIRTUAL TABLE foods_fts USING fts5(food_id UNINDEXED,version_id UNINDEXED,search_name)',
  ]) {
    await db.execute(sql);
  }
  await db.insert('sources', {
    'source_id': 'AL-OFF',
    'name': 'Open Food Facts',
    'publisher': 'OFF',
    'url': 'https://fixture.invalid',
    'license_label': 'ODbL',
    'license_url': 'https://fixture.invalid',
    'attribution': '',
    'version': '1',
    'conditions_json': '[]',
  });
  for (final (i, (key, unit)) in [
    ('energy_kcal', 'kcal'),
    ('protein_g', 'g'),
    ('sodium_mg', 'mg'),
    ('sugars_g', 'g'),
  ].indexed) {
    await db.insert('nutrient_columns', {
      'column_id': i,
      'source_column_key': key,
      'source_id': 'AL-OFF',
      'name_original': key,
      'unit': unit,
      'nutrient_id': key,
      'method_id': 'label',
    });
  }
  if (version != null) {
    await db.insert('metadata', {'key': 'version', 'value': version});
  }
  for (final (i, f) in foods.indexed) {
    List<Object?> cell(int c, String state, String? v, String? upper) => [
      c,
      state,
      v,
      upper,
      v ?? '',
      '100',
      'g',
    ];
    await db.insert('foods', {
      'row_key': i,
      'food_id': _id(f),
      'version_id': _sha('v1${f.code}'),
      'source_id': 'AL-OFF',
      'source_food_id': f.code,
      'source_version': '1',
      'name_original': f.name,
      'name_locale': f.locale,
      'basis_quantity': '100',
      'basis_unit': 'g',
      'preparation': '',
      'brand': 'Marca',
      'search_name': LocalFoodRepository.normalize(f.name),
      'canonical_nutrients_json': jsonEncode([
        [0, true, '250', null],
        [1, true, '8.5', null],
        [2, true, null, '5'],
        [3, true, '3', null],
      ]),
      'original_nutrients_json': jsonEncode([
        cell(0, 'numeric', '250', null),
        cell(1, 'numeric', '8.5', null),
        cell(2, 'less_than', null, '5'),
        cell(3, 'numeric', '3', null),
      ]),
      'portions_json': jsonEncode([
        {
          'id': 'p1',
          'label': '30 g',
          'quantity': '30',
          'unit': 'g',
          'condition': 'declared serving',
          'sourceId': 'AL-OFF',
        },
      ]),
    });
    await db.insert('foods_fts', {
      'rowid': i,
      'food_id': _id(f),
      'version_id': _sha('v1${f.code}'),
      'search_name': LocalFoodRepository.normalize(f.name),
    });
    await db.insert('barcodes', {
      'code': f.code,
      'normalized_code': f.code.padLeft(14, '0'),
      'food_id': _id(f),
      'version_id': _sha('v1${f.code}'),
    });
    for (final label in f.labels) {
      await db.insert('food_labels', {'label': label, 'food_row_key': i});
    }
  }
}

Future<Database> _memory(List<_Food> foods) async {
  final db = await databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(singleInstance: false),
  );
  await _fill(db, foods);
  addTearDown(db.close);
  return db;
}

class _Version extends CatalogInstaller {
  final String version;
  _Version(this.version);
  @override
  Future<Map<String, dynamic>> manifest() async => {'version': version};
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  String code(int n) => '${78900000000 + n}';

  Future<(LocalFoodRepository, List<FoodCollectionDatabase>)> repository(
    List<_Food> main,
    Map<String, List<_Food>> added, {
    Map<String, List<String>> labels = const {},
  }) async {
    final db = await _memory(main);
    final collections = [
      for (final MapEntry(:key, :value) in added.entries)
        FoodCollectionDatabase(key, await _memory(value)),
    ];
    return (
      LocalFoodRepository(
        () async => db,
        collections: () async => collections,
        labels: () async => jsonEncode({'labels': labels}),
      ),
      collections,
    );
  }

  test('pages over the main catalog and two kitchens read as one', () async {
    // Names with accents and other alphabets, repeated names and one food in
    // both kitchens, at every position of the pages.
    final all = [
      for (var i = 0; i < 90; i++)
        _food(
          'Massa ${['Ágata', 'zebra', 'ß fina', 'ż krem', '面 um'][i % 5]} ${i ~/ 3}',
          code(i),
          locale: i % 7 == 0 ? 'pt' : 'und',
        ),
    ];
    final (foods, _) = await repository(
      [for (var i = 0; i < 90; i += 3) all[i]],
      {
        'italian': [
          for (var i = 0; i < 90; i++)
            if (i % 3 == 1 || i % 10 == 2) all[i],
        ],
        'american': [for (var i = 2; i < 90; i += 3) all[i]],
      },
    );
    final single = LocalFoodRepository(() => _memory(all));

    Future<List<String>> read(LocalFoodRepository from) async {
      final ids = <String>[];
      String? cursor;
      do {
        final page = await from.localizedList(
          locale: 'pt-BR',
          q: 'massa',
          cursor: cursor,
        );
        ids.addAll(page.items.map((f) => f.id));
        cursor = page.nextCursor;
      } while (cursor != null);
      return ids;
    }

    final expected = await read(single);
    expect(expected.toSet().length, 90);
    expect(await read(foods), expected);
  });

  test(
    'a label shows only what declares it, and never asks the server',
    () async {
      final (foods, _) = await repository(
        [_food('Molho de tomate', code(1)), _food('Molho de carne', code(2))],
        {
          'japanese': [
            _food('Molho shoyu', code(3), labels: ['vegan', 'halal']),
            _food('Molho de peixe', code(4)),
          ],
        },
        labels: {
          'vegan': [code(1)],
          'halal': <String>[],
        },
      );
      Future<List<String>> names(String label, [String q = '']) async => [
        for (final f in (await foods.labelledList(label: label, q: q)).items)
          f.name,
      ];
      expect(await names('vegan', 'molho'), ['Molho de tomate', 'Molho shoyu']);
      expect(await names('vegan'), ['Molho de tomate', 'Molho shoyu']);
      expect(await names('halal', 'molho'), ['Molho shoyu']);
      expect(await names('kosher'), isEmpty);
      await expectLater(names('unknown'), throwsFormatException);

      // The list was made for another catalog: its marks do not apply.
      final db = await _memory([_food('Molho de tomate', code(1))]);
      Future<int> marked(String version) async => (await LocalFoodRepository(
        () async => db,
        installer: _Version(version),
        collections: () async => const [],
        labels: () async => jsonEncode({
          'catalogVersion': 'v1',
          'labels': {
            'vegan': [code(1)],
          },
        }),
      ).labelledList(label: 'vegan')).items.length;
      expect(await marked('v1'), 1);
      expect(await marked('v2'), 0);
    },
  );

  test('a food of both keeps the version of the main catalog', () async {
    final (foods, _) = await repository(
      [
        _food('Arroz cozido', code(1)),
        for (var i = 10; i < 35; i++) _food('Arroz ${i}a', code(i)),
      ],
      {
        'arabian': [_food('Arroz', code(1)), _food('Arroz zaatar', code(2))],
      },
    );
    final first = await foods.list(q: 'arroz');
    final second = await foods.list(q: 'arroz', cursor: first.nextCursor);
    final names = [...first.items, ...second.items].map((f) => f.name);
    expect(names.length, 27);
    expect(names.first, 'Arroz cozido');
    expect(names.where((n) => n == 'Arroz cozido').length, 1);
  });

  test('a label and a source are never chosen together', () async {
    final (foods, _) = await repository([_food('Arroz', code(1))], {});
    final controller = FoodController(foods);
    addTearDown(controller.dispose);
    await controller.load(sourceId: 'AL-TACO');
    await controller.load(label: 'vegan');
    expect((controller.sourceId, controller.label), ('', 'vegan'));
    await controller.load(sourceId: 'AL-TACO');
    expect((controller.sourceId, controller.label), ('AL-TACO', ''));
  });

  test('a kitchen that cannot be read does not stop the search', () async {
    final package = [
      for (var digit = 0; digit < 10; digit++) '789100010010$digit',
    ].firstWhere(LocalFoodRepository.validBarcode);
    final (foods, collections) = await repository(
      [_food('Arroz', code(1))],
      {
        'arabian': [_food('Arroz com lentilha', package)],
      },
    );
    expect((await foods.list(q: 'arroz')).items.length, 2);
    final read = (await foods.barcode(package)).single;
    expect(read.name, 'Arroz com lentilha');
    expect((await foods.detail(read)).nutrients.length, 4);
    await collections.single.database.close();
    expect((await foods.list(q: 'arroz')).items.single.name, 'Arroz');
  });

  group('recording a food of a kitchen', () {
    late Database diary;
    late OfflineNutritionRepository repo;
    late LocalFoodRepository foods;
    final pasta = _food('Massa\t fresca ', code(7));

    setUp(() async {
      diary = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          singleInstance: false,
          onCreate: (db, _) => NutritionLocalStore.createSchema(db),
        ),
      );
      final (r, _) = await repository(
        [_food('Arroz', code(1))],
        {
          'italian': [pasta],
        },
      );
      foods = r;
      repo = OfflineNutritionRepository(
        store: NutritionLocalStore(
          accountId: 'a',
          currentAccountId: () => 'a',
          databaseOpener: () async => diary,
        ),
        autoSync: false,
        catalog: foods,
      );
    });
    tearDown(() async {
      repo.dispose();
      await diary.close();
    });

    Json item(_Food f, {String quantity = '50', Json? portion}) => {
      'foodId': _id(f),
      'foodVersion': _sha('v1${f.code}'),
      'quantity': quantity,
      'unit': 'g',
      'preparation': '',
      'occurredAt': '2026-11-17T12:00:00Z',
      'timezone': '-03:00',
      'quantityEvidence': 'measured',
      'revision': 0,
      'portion': ?portion,
    };

    test('makes one personal copy, with the same numbers', () async {
      final before = {
        for (final n in await repo.previewNutrients(
          _id(pasta),
          _sha('v1${pasta.code}'),
          '50',
          'g',
        ))
          n['nutrientId']: n['value'],
      };
      final entry = await repo.saveEntry(item(pasta), mutationKey());
      expect(entry['foodId'], startsWith('own:'));
      final after = {
        for (final n in objects(object(entry['calculation'])['nutrients']))
          n['nutrientId']: n['value'],
      };
      expect(after['energy_kcal'], '125');
      for (final id in ['energy_kcal', 'protein_g', 'sodium_mg']) {
        expect(after[id], before[id], reason: id);
      }
      expect(after['sodium_mg'], isNull, reason: 'a limit is not a value');

      // Again, inside a meal and with a portion of the package.
      await repo.createMeal({
        'title': 'Almoço',
        'occurredAt': '2026-11-17T12:00:00Z',
        'timezone': '-03:00',
        'reviewed': true,
        'items': [
          item(
            pasta,
            quantity: '60',
            portion: {
              'id': 'p1',
              'label': '30 g',
              'quantity': '30',
              'unit': 'g',
              'condition': 'declared serving',
              'sourceId': 'AL-OFF',
              'count': '2',
            },
          ),
          item(_food('Arroz', code(1))),
        ],
      }, mutationKey());
      final queue = await diary.query('outbox', orderBy: 'rowid');
      expect(queue.map((o) => o['kind']), [
        'food.create',
        'entry.create',
        'meal.create',
      ]);
      final food = object(jsonDecode(queue.first['body'] as String));
      expect(food['name'], 'Massa fresca');
      expect(food['preparation'], 'Open Food Facts');
      expect(
        objects(food['nutrients']).map((n) => '${n['name']} ${n['value']}'),
        ['energy 250', 'protein 8.5', 'sodium null', 'sugars 3'],
      );
      final meal = object(jsonDecode(queue.last['body'] as String));
      expect(objects(meal['items']).first['foodId'], startsWith('own:'));
      expect(objects(meal['items']).first['portion'], isNotNull);
      expect(objects(meal['items']).last['foodId'], _id(_food('', code(1))));
    });
  });

  group('installing', () {
    late Directory folder;
    late SimpleKeyPair key;
    late String trust;
    const channel = MethodChannel('plugins.flutter.io/path_provider');

    setUp(() async {
      folder = await Directory.systemTemp.createTemp('collections');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async => folder.path);
      key = await Ed25519().newKeyPair();
      trust = jsonEncode({
        'keys': [
          {
            'keyId': 'k',
            'algorithm': 'Ed25519',
            'publicKey': base64Encode((await key.extractPublicKey()).bytes),
          },
        ],
      });
    });
    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      await folder.delete(recursive: true);
    });
    CatalogInstaller installer() =>
        CatalogInstaller(readAsset: (_) async => trust);

    Future<String> package(
      String id,
      List<_Food> foods, {
      String contract = 'trainforge.food-collection/1',
      bool damaged = false,
    }) async {
      final version = _sha('$id${foods.length}');
      final path = '${folder.path}/$id-${foods.length}.sqlite';
      final db = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      await _fill(db, foods, version: version);
      await db.close();
      final raw = await File(path).readAsBytes();
      final packed = gzip.encode(raw);
      final payload = utf8.encode(
        jsonEncode({
          'contract': contract,
          'schemaVersion': 1,
          'collection': id,
          'version': version,
          'file': 'catalog.sqlite.gz',
          'bytes': packed.length,
          'sha256': hashes.sha256.convert(packed).toString(),
          'databaseBytes': raw.length,
          'databaseSha256': hashes.sha256.convert(raw).toString(),
        }),
      );
      final envelope = utf8.encode(
        jsonEncode({
          'keyId': 'k',
          'payload': base64Encode(payload),
          'signature': base64Encode(
            (await Ed25519().sign(payload, keyPair: key)).bytes,
          ),
        }),
      );
      if (damaged) packed[packed.length ~/ 2] ^= 1;
      final archive = Archive();
      for (final (name, bytes) in [
        ('manifest.json', envelope),
        ('catalog.sqlite.gz', packed),
      ]) {
        archive.addFile(
          ArchiveFile(name, bytes.length, bytes)
            ..compression = CompressionType.none,
        );
      }
      final zip = File('${folder.path}/$id-${foods.length}.zip');
      await zip.writeAsBytes(ZipEncoder().encode(archive));
      return zip.path;
    }

    test('adds, replaces and removes a kitchen, freeing the space', () async {
      final app = installer();
      expect(await app.collections(), isEmpty);
      await app.installCollection(
        await package('italian', [_food('Massa', code(1))]),
        'italian',
      );
      expect((await app.collections()).map((c) => c.id), ['italian']);

      // Another app start reads the same file.
      final next = installer();
      expect((await next.collections()).single.id, 'italian');
      for (final c in await next.collections()) {
        await c.database.close();
      }

      await app.installCollection(
        await package('italian', [
          _food('Massa', code(1)),
          _food('Molho', code(2)),
        ]),
        'italian',
      );
      final dir = Directory('${folder.path}/food_catalog/collections');
      int databases() =>
          dir.listSync().where((f) => f.path.endsWith('.sqlite')).length;
      expect(databases(), 1, reason: 'the replaced one is deleted');

      await app.removeCollection('italian');
      expect(await app.collections(), isEmpty);
      expect(dir.listSync(), isEmpty);
    });

    test('installing again repairs a damaged file', () async {
      final app = installer();
      final zip = await package('italian', [_food('Massa', code(1))]);
      await app.installCollection(zip, 'italian');
      final database = Directory('${folder.path}/food_catalog/collections')
          .listSync()
          .whereType<File>()
          .singleWhere((f) => f.path.endsWith('.sqlite'));
      await database.writeAsBytes([1, 2, 3]);
      expect(await app.collections(), isEmpty);
      await app.installCollection(zip, 'italian');
      expect((await app.collections()).single.id, 'italian');
      await app.removeCollection('italian');
    });

    test('a broken download keeps what was installed', () async {
      final app = installer();
      await app.installCollection(
        await package('italian', [_food('Massa', code(1))]),
        'italian',
      );
      final foods = [_food('Massa', code(1)), _food('Molho', code(2))];
      await expectLater(
        app.installCollection(
          await package('italian', foods, damaged: true),
          'italian',
        ),
        throwsA(anything),
      );
      await expectLater(
        app.installCollection(await package('arabian', foods), 'japanese'),
        throwsFormatException,
      );
      expect((await app.collections()).single.id, 'italian');
      await app.removeCollection('italian');
    });

    test(
      'a kitchen is never taken for the main catalog, nor the opposite',
      () async {
        final app = installer();
        final foods = [_food('Massa', code(1))];
        await expectLater(
          app.importArchive(await package('italian', foods)),
          throwsFormatException,
        );
        await expectLater(
          app.installCollection(
            await package(
              'japanese',
              foods,
              contract: 'trainforge.food-catalog/1',
            ),
            'japanese',
          ),
          throwsFormatException,
        );
      },
    );
  });
}
