import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trainforge/features/food_reference/data/local_food_repository.dart';
import 'package:trainforge/features/nutrition/data/nutrition_local_store.dart';
import 'package:trainforge/features/nutrition/data/offline_nutrition_repository.dart';
import 'package:trainforge/features/nutrition/domain/nutrition.dart';

/// A server double that keeps the rules the queue depends on: it refuses the
/// foods in [refused], confirms the rest and answers a delete with the record
/// it had, now with `deletedAt` (as the Go API does).
class _Server implements HttpClientAdapter {
  final refused = <String>{};
  final received = <String>[];
  final records = <String, Json>{};
  bool refuseUpdates = false;
  int _sequence = 0;

  /// Changes made elsewhere, answered by the next pull.
  final changes = <Json>[];
  bool refusePhotos = false;

  /// Answers as the API does without the health permission: 403, except for
  /// deletes and reads.
  bool withoutPermission = false;

  /// The app computes the entry; the double echoes what the app stored.
  Future<Json?> Function(String localId)? local;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    if (options.path.endsWith('/media') && refusePhotos) {
      return ResponseBody.fromString('{}', 415);
    }
    if (options.path.contains('/food-contributions')) {
      return _json({'id': 'c-1', 'status': 'submitted'});
    }
    if (!options.path.endsWith('/sync')) {
      final items = [...changes];
      changes.clear();
      return _json({'items': items, 'nextCursor': 'cursor', 'hasMore': false});
    }
    final operation = objects(object(options.data)['operations']).single;
    final kind = operation['kind'] as String;
    final id = operation['localId'] as String;
    final wire = object(operation['body']);
    if (withoutPermission && !kind.endsWith('.delete')) {
      return ResponseBody.fromString(
        jsonEncode({'code': 'health_consent_required'}),
        403,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    received.add('$kind ${wire['name'] ?? id}');
    if (refused.contains(wire['name'])) {
      return _result(operation, 'invalid', code: 'invalid_nutrition_request');
    }
    if (refuseUpdates && kind.endsWith('.update')) {
      return _result(operation, 'invalid', code: 'invalid_nutrition_request');
    }
    Json value;
    if (kind == 'food.create') {
      final remote = 'own:${_uuid(++_sequence)}';
      value = OfflineNutritionRepository.ownFood(wire, remote);
      records[id] = value;
    } else if (kind.endsWith('.create')) {
      value = {
        ...object(jsonDecode(jsonEncode(await local!(id)))),
        'id': _uuid(++_sequence),
        'foodId': wire['foodId'],
        'foodVersion': wire['foodVersion'],
        'deletedAt': null,
      };
      records[value['id'] as String] = value;
    } else {
      value = {
        ...records[operation['remoteId']]!,
        'deletedAt': '2026-11-17T13:00:00Z',
      };
    }
    return _result(operation, 'confirmed', value: value);
  }

  static String _uuid(int n) =>
      '99999999-9999-4999-8999-${'$n'.padLeft(12, '0')}';

  ResponseBody _result(
    Json operation,
    String status, {
    String? code,
    Json? value,
  }) => _json({
    'contract': 'trainforge.nutrition-sync/1',
    'results': [
      {
        'operationId': operation['operationId'],
        'localId': operation['localId'],
        'status': status,
        'code': ?code,
        if (value != null) ...{'remoteId': value['id'], 'value': value},
      },
    ],
  });

  static ResponseBody _json(Json value) => ResponseBody.fromString(
    jsonEncode(value),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  const account = '11111111-1111-4111-8111-111111111111';
  String key(int n) => '33333333-3333-4333-8333-${'$n'.padLeft(12, '0')}';

  late Database db;
  late NutritionLocalStore store;
  late OfflineNutritionRepository repository;
  late _Server server;
  late bool allowed;
  late int asked;
  late bool Function() reconciled;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: false,
        onCreate: (db, _) => NutritionLocalStore.createSchema(db),
      ),
    );
    store = NutritionLocalStore(
      accountId: account,
      currentAccountId: () => account,
      databaseOpener: () async => db,
    );
    server = _Server()..local = (id) => store.resource('entry', id);
    allowed = true;
    asked = 0;
    reconciled = () => false;
    repository = OfflineNutritionRepository(
      store: store,
      autoSync: false,
      syncAllowed: () => allowed,
      healthRefused: () async {
        asked++;
        return reconciled();
      },
      catalog: LocalFoodRepository(
        () async => throw StateError('Public catalog not used in this fixture'),
      ),
      dio: Dio(BaseOptions(baseUrl: 'https://fixture.invalid'))
        ..httpClientAdapter = server,
    );
  });
  tearDown(() async {
    repository.dispose();
    await db.close();
  });

  Future<Json> food(String name, int n) => repository.createFood({
    'name': name,
    'preparation': '',
    'basis': {'quantity': '100', 'unit': 'g'},
    'nutrients': [
      {'name': 'Energia', 'unit': 'kcal', 'value': '100'},
    ],
  }, key(n));
  Future<Json> eat(Json food, int n) => repository.saveEntry({
    'foodId': food['id'],
    'foodVersion': food['versionId'],
    'quantity': '50',
    'unit': 'g',
    'preparation': '',
    'occurredAt': '2026-11-17T12:00:00Z',
    'timezone': '-03:00',
    'quantityEvidence': 'measured',
    'revision': 0,
  }, key(n));
  Future<String> state(int n) async =>
      (await db.query(
            'outbox',
            where: 'operation_id=?',
            whereArgs: [key(n)],
          )).single['state']
          as String;
  Future<void> delete(Json entry, int n) => repository.deleteEntry(
    entry['id'] as String,
    object(entry['calculation'])['revision'] as int,
    key(n),
  );

  test('deleting a synchronized record is confirmed, not a conflict', () async {
    final entry = await eat(await food('Arroz', 1), 2);
    await repository.synchronize();
    expect(repository.syncFailure, isNull);
    expect(await state(2), 'confirmed');

    await delete(entry, 3);
    await repository.synchronize();

    expect(await state(3), 'confirmed');
    expect(repository.pendingCount, 0);
    expect(repository.conflictCount, 0);
    expect((await repository.entries('2026-11-17', '-03:00')).items, isEmpty);
  });

  test('a false delete conflict left by an older version is settled', () async {
    final entry = await eat(await food('Arroz', 1), 2);
    await repository.synchronize();
    await delete(entry, 3);
    await repository.synchronize();
    // What version 0.5.29 left on the phone after the same steps.
    final saved = object(
      jsonDecode(
        (await db.query(
              'resources',
              where: 'entity=? AND id=?',
              whereArgs: ['entry', key(2)],
            )).single['value']
            as String,
      ),
    );
    await db.update(
      'outbox',
      {'state': 'conflict', 'code': 'calculation_mismatch'},
      where: 'operation_id=?',
      whereArgs: [key(3)],
    );
    await db.insert('conflicts', {
      'entity': 'entry',
      'id': key(2),
      'value': jsonEncode({
        ...saved,
        'id': '99999999-9999-4999-8999-000000000002',
      }),
    });

    await repository.synchronize();

    expect(await state(3), 'confirmed');
    expect(await db.query('conflicts'), isEmpty);
    expect(repository.conflictCount, 0);
    expect((await repository.entries('2026-11-17', '-03:00')).items, isEmpty);
  });

  test(
    'a refusal for lack of permission keeps everything on the phone',
    () async {
      server.withoutPermission = true;
      await eat(await food('Arroz', 1), 2);

      await repository.synchronize();

      expect(repository.syncFailure, 'consent');
      expect(asked, 1);
      expect(repository.pendingCount, 2);
      expect(repository.conflictCount, 0, reason: 'nothing to review');
      expect(
        (await repository.entries('2026-11-17', '-03:00')).items.length,
        1,
      );

      // The decision had not arrived: it is sent and the same records go.
      reconciled = () {
        server.withoutPermission = false;
        return true;
      };
      await repository.synchronize();
      expect(repository.syncFailure, isNull);
      expect(await state(1), 'confirmed');
      expect(await state(2), 'confirmed');
      expect(asked, 2);
    },
  );

  test('without permission only deletes leave the phone', () async {
    final entry = await eat(await food('Arroz', 1), 2);
    await repository.synchronize();
    server.received.clear();
    allowed = false;
    server.withoutPermission = true;
    await delete(entry, 3);
    await food('Feijão', 4);

    await repository.synchronize();

    expect(server.received, ['entry.delete ${key(2)}']);
    expect(await state(3), 'confirmed');
    expect(await state(4), 'pending');
    expect(repository.syncFailure, 'consent');
    expect(asked, 0);
  });

  test('a refused food holds only the records that use it', () async {
    server.refused.add('Rótulo recusado');
    final refused = await food('Rótulo recusado', 1);
    await eat(refused, 2);
    final accepted = await food('Feijão', 3);
    await eat(accepted, 4);

    await repository.synchronize();

    expect(await state(1), 'invalid');
    expect(await state(2), 'pending');
    expect(await state(3), 'confirmed');
    expect(await state(4), 'confirmed');
    expect(repository.pendingCount, 2);
    expect(repository.conflictCount, 1, reason: 'the refusal is reviewable');
  });

  test('retrying a refused food also sends what was waiting for it', () async {
    server.refused.add('Rótulo recusado');
    await eat(await food('Rótulo recusado', 1), 2);
    await repository.synchronize();
    server.received.clear();
    await repository.synchronize();
    expect(server.received, isEmpty, reason: 'no silent loop of refusals');

    server.refused.clear();
    await repository.retryRefused(key(1));

    expect(await state(1), 'confirmed');
    expect(await state(2), 'confirmed');
    expect(repository.pendingCount, 0);
  });

  test('a refused food can stay only on the phone', () async {
    server.refused.add('Rótulo recusado');
    await eat(await food('Rótulo recusado', 1), 2);
    await repository.synchronize();
    await repository.keepOnPhone(key(1));
    expect(await state(1), 'kept');
    expect(await state(2), 'kept');
    expect(repository.pendingCount, 0);
    expect(repository.conflictCount, 0);
    expect(
      (await repository.entries('2026-11-17', '-03:00')).items,
      hasLength(1),
      reason: 'the diary on the phone keeps it',
    );
    // Eaten again later: it stays with the food, not waiting forever.
    await eat(object(await store.resource('food', 'own:${key(1)}')), 3);
    await repository.synchronize();
    expect(await state(3), 'kept');
    expect(repository.pendingCount, 0);
  });

  test('what stays on the phone is not replaced by the server', () async {
    final arroz = await food('Arroz', 1);
    final entry = await eat(arroz, 2);
    await repository.synchronize();
    // The person corrects it to 80 g and the server refuses the correction.
    await repository.saveEntry(
      {
        'foodId': arroz['id'],
        'foodVersion': arroz['versionId'],
        'quantity': '80',
        'unit': 'g',
        'preparation': '',
        'occurredAt': '2026-11-17T12:00:00Z',
        'timezone': '-03:00',
        'quantityEvidence': 'measured',
        'revision': object(entry['calculation'])['revision'],
      },
      key(3),
      id: key(2),
    );
    server.refuseUpdates = true;
    await repository.synchronize();
    expect(await state(3), 'invalid');
    await repository.keepOnPhone(key(3));
    expect(repository.pendingCount, 0);

    // Another phone touched the same record: its version arrives here.
    server.changes.add({
      'entity': 'entry',
      'id': server.records.keys.last,
      'deleted': false,
      'value': jsonDecode(jsonEncode(server.records.values.last)),
    });
    await repository.synchronize();
    expect(repository.syncFailure, isNull);
    final items = (await repository.entries('2026-11-17', '-03:00')).items;
    expect(jsonEncode(items.single), contains('"80"'));
  });

  test('more than a hundred held records do not stop the others', () async {
    server.refused.add('Rótulo recusado');
    final refused = await food('Rótulo recusado', 1);
    for (var n = 0; n < 101; n++) {
      await eat(refused, 100 + n);
    }
    await food('Feijão', 2);
    await repository.synchronize();
    expect(await state(2), 'confirmed');
  });

  test('a refused label photo waits for the person', () async {
    server.refusePhotos = true;
    final dir = await Directory.systemTemp.createTemp('tf-photo-');
    addTearDown(() => dir.delete(recursive: true));
    final photo = File('${dir.path}/a.jpg')
      ..writeAsBytesSync([255, 216, 255, 0]);
    await repository.contribute({'name': 'Granola'}, photoPaths: [photo.path]);
    await repository.synchronize();
    expect(repository.syncFailure, isNull);
    expect(repository.conflictCount, 1);
    final waiting = (await repository.conflicts()).single;
    expect(object(waiting['body'])['name'], 'Granola');

    await repository.retryRefused(waiting['operation_id'] as String);
    expect(repository.conflictCount, 1, reason: 'refused again');
    await repository.keepOnPhone(waiting['operation_id'] as String);
    expect(repository.conflictCount, 0);
    expect(repository.pendingCount, 0);
  });

  test('deleting a record that never left the phone sends nothing', () async {
    server.refused.add('Rótulo recusado');
    final entry = await eat(await food('Rótulo recusado', 1), 2);
    await repository.synchronize();
    await delete(entry, 3);
    server.received.clear();
    await repository.synchronize();
    expect(server.received, isEmpty);
    expect(await state(2), 'cancelled');
  });
}
