import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart' as hashes;
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:path/path.dart' as paths;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Foods of one kitchen, kept beside the main catalog and never in its place.
class FoodCollectionDatabase {
  final String id;
  final Database database;
  const FoodCollectionDatabase(this.id, this.database);
}

/// Public catalog files contain no account data. Only trusted signed snapshots
/// are opened; updates never overwrite a file currently used by a connection.
class CatalogInstaller {
  static const assetPrefix = 'assets/food_catalog/';
  static const _channel = MethodChannel('trainforge/catalog_assets');
  Future<Database>? _opening;
  Database? _database;
  bool get ready => _database?.isOpen == true;
  Map<String, dynamic>? _activeManifest;
  Future<Map<String, dynamic>> manifest() async {
    await open();
    return _activeManifest!;
  }

  final Future<String> Function(String) readAsset;
  CatalogInstaller({Future<String> Function(String)? readAsset})
    : readAsset = readAsset ?? rootBundle.loadString;

  int _databaseBytes(Map<String, dynamic> manifest) =>
      manifest['databaseBytes'] as int? ?? manifest['bytes'] as int;
  String _databaseHash(Map<String, dynamic> manifest) =>
      manifest['databaseSha256'] as String? ?? manifest['sha256'] as String;

  Future<Directory> _directory() async {
    final support = await getApplicationSupportDirectory();
    return Directory(
      paths.join(support.path, 'food_catalog'),
    ).create(recursive: true);
  }

  static const _catalog = 'trainforge.food-catalog/1';

  /// A contract of its own: an app that only knows the catalog refuses a
  /// collection instead of replacing the catalog with it.
  static const _collection = 'trainforge.food-collection/1';

  Future<Map<String, dynamic>> verifyEnvelope(
    String envelope, {
    String contract = _catalog,
  }) async {
    final trust =
        jsonDecode(await readAsset('${assetPrefix}trust.json')) as Map;
    final signed = jsonDecode(envelope) as Map;
    final keys = trust['keys'] as List;
    final matching = keys
        .where((v) => (v as Map)['keyId'] == signed['keyId'])
        .toList();
    if (matching.length != 1 || matching.single['algorithm'] != 'Ed25519') {
      throw const FormatException('Catalog signing key is not trusted');
    }
    final payload = base64Decode(signed['payload'] as String);
    final signature = Signature(
      base64Decode(signed['signature'] as String),
      publicKey: SimplePublicKey(
        base64Decode(matching.single['publicKey'] as String),
        type: KeyPairType.ed25519,
      ),
    );
    if (!await Ed25519().verify(payload, signature: signature)) {
      throw const FormatException('Catalog signature does not match');
    }
    final manifest = Map<String, dynamic>.from(
      jsonDecode(utf8.decode(payload)) as Map,
    );
    if (manifest['contract'] != contract ||
        manifest['schemaVersion'] != 1 ||
        !const {
          'catalog.sqlite',
          'catalog.sqlite.gz',
        }.contains(manifest['file']) ||
        !RegExp(
          r'^[a-f0-9]{64}$',
        ).hasMatch(manifest['sha256'] as String? ?? '') ||
        !RegExp(
          r'^[a-f0-9]{64}$',
        ).hasMatch(manifest['version'] as String? ?? '') ||
        manifest['bytes'] is! int ||
        (manifest['bytes'] as int) <= 0) {
      throw const FormatException('Catalog format is unsupported');
    }
    if (manifest['file'] == 'catalog.sqlite.gz' &&
        (manifest['databaseBytes'] is! int ||
            (manifest['databaseBytes'] as int) <= 0 ||
            !RegExp(
              r'^[a-f0-9]{64}$',
            ).hasMatch(manifest['databaseSha256'] as String? ?? ''))) {
      throw const FormatException('Uncompressed catalog integrity is missing');
    }
    return manifest;
  }

  Future<void> _verifyFile(File file, Map<String, dynamic> manifest) async {
    if (await file.length() != _databaseBytes(manifest) ||
        await _sha256OffMain(file.path) != _databaseHash(manifest)) {
      throw const FormatException('Catalog integrity check failed');
    }
    // Android's FTS4 integrity check needs a writable connection. Opening one
    // also adds Android's locale metadata, changing the signed file. Validate a
    // disposable copy, then keep the original byte-for-byte for activation.
    final verification = await Directory(
      paths.dirname(file.path),
    ).createTemp('.verification-');
    Database? db;
    try {
      final copy = await file.copy(
        paths.join(verification.path, 'catalog.sqlite'),
      );
      db = await openDatabase(copy.path, singleInstance: false);
      final check = await db.rawQuery('PRAGMA quick_check');
      final version = await db.query(
        'metadata',
        where: 'key=?',
        whereArgs: ['version'],
      );
      if (check.single.values.single != 'ok') {
        throw const FormatException('Catalog SQLite integrity check failed');
      }
      if (version.single['value'] != manifest['version']) {
        throw const FormatException('Catalog database version does not match');
      }
    } finally {
      await db?.close();
      await verification.delete(recursive: true);
    }
    if (await file.length() != _databaseBytes(manifest) ||
        await _sha256OffMain(file.path) != _databaseHash(manifest)) {
      throw const FormatException('Catalog changed during database validation');
    }
  }

  Future<Database> open() => _opening ??= _open().catchError((Object error) {
    _opening = null;
    throw error;
  });

  Future<Database> _open() async {
    final dir = await _directory();
    final installed = File(paths.join(dir.path, 'active.json'));
    if (await installed.exists()) {
      final envelope = await installed.readAsString();
      final manifest = await verifyEnvelope(envelope);
      final bundled = await verifyEnvelope(
        await readAsset('${assetPrefix}manifest.json'),
      );
      final marker = File(paths.join(dir.path, 'bundled.sha256'));
      final previousBundle = await marker.exists()
          ? await marker.readAsString()
          : null;
      // A newly installed APK publishes a complete newer snapshot. Apply that
      // snapshot when its signed package differs from the active one.
      if (previousBundle != bundled['sha256']) {
        return _installBundled(dir);
      }
      final file = File(
        paths.join(dir.path, '${_databaseHash(manifest)}.sqlite'),
      );
      // Every installation/update validates the entire hash. Later openings
      // still validate signature, size, and SQLite; no full-file RAM allocation.
      if (await file.exists() &&
          await file.length() == _databaseBytes(manifest)) {
        _database = await openDatabase(
          file.path,
          readOnly: true,
          singleInstance: false,
        );
        _activeManifest = manifest;
        return _database!;
      }
    }
    return _installBundled(dir);
  }

  Future<Database> _installBundled(Directory dir) async {
    final envelope = await readAsset('${assetPrefix}manifest.json');
    final manifest = await verifyEnvelope(envelope);
    final destination = File(
      paths.join(dir.path, '${_databaseHash(manifest)}.sqlite'),
    );
    if (!await destination.exists()) {
      final temporary = File('${destination.path}.tmp');
      if (await temporary.exists()) await temporary.delete();
      try {
        await _channel.invokeMethod<int>('copyAsset', {
          'asset': '$assetPrefix${manifest['assetFile'] ?? manifest['file']}',
          'destination': temporary.path,
          'decompressGzip': (manifest['assetFile'] ?? manifest['file'])
              .toString()
              .endsWith('.gz'),
          'maxBytes': _databaseBytes(manifest),
        });
        await _verifyFile(temporary, manifest);
        await temporary.rename(destination.path);
      } finally {
        if (await temporary.exists()) await temporary.delete();
      }
    } else {
      await _verifyFile(destination, manifest);
    }
    await _activate(dir, envelope);
    await File(
      paths.join(dir.path, 'bundled.sha256'),
    ).writeAsString(manifest['sha256'] as String, flush: true);
    _database = await openDatabase(
      destination.path,
      readOnly: true,
      singleInstance: false,
    );
    _activeManifest = manifest;
    await removeOtherCatalogs(dir, destination.path);
    return _database!;
  }

  /// A replaced catalog (about 100 MB) is not kept: it can be installed
  /// again from the app or its signed package. Best effort: a file in use
  /// goes at the next change.
  @visibleForTesting
  static Future<void> removeOtherCatalogs(Directory dir, String keep) async {
    await for (final file in dir.list()) {
      if (file is! File ||
          !RegExp(
            r'^[a-f0-9]{64}\.sqlite$',
          ).hasMatch(paths.basename(file.path)) ||
          paths.equals(file.path, keep)) {
        continue;
      }
      try {
        await file.delete();
      } catch (_) {}
    }
  }

  Future<void> _activate(Directory dir, String envelope) async {
    final temporary = File(paths.join(dir.path, 'active.json.tmp'));
    await temporary.writeAsString(envelope, flush: true);
    await temporary.rename(paths.join(dir.path, 'active.json'));
  }

  /// A ZIP contains only manifest.json and catalog.sqlite. The trust file is
  /// always bundled in the APK, never accepted from the imported archive.
  /// [use] receives the signed envelope and the verified database, still under
  /// a temporary name: nothing installed changes before it.
  Future<void> _unpack(
    String path,
    Directory dir,
    String contract,
    Future<void> Function(
      String envelope,
      Map<String, dynamic> manifest,
      File verified,
    )
    use,
  ) async {
    final input = InputFileStream(path);
    File? temporary;
    File? compressed;
    try {
      final archive = ZipDecoder().decodeStream(input);
      if (archive.files.length != 2) {
        throw const FormatException(
          'Catalog archive must contain exactly two files',
        );
      }
      final manifests = archive.files
          .where((f) => f.name == 'manifest.json' && f.isFile)
          .toList();
      if (manifests.length != 1 ||
          manifests.single.size > 262144 ||
          manifests.single.compression != CompressionType.none ||
          manifests.single.isSymbolicLink) {
        throw const FormatException('Invalid catalog archive');
      }
      final envelope = utf8.decode(manifests.single.content);
      final manifest = await verifyEnvelope(envelope, contract: contract);
      final databases = archive.files
          .where((f) => f.name == manifest['file'] && f.isFile)
          .toList();
      if (databases.length != 1) {
        throw const FormatException('Catalog payload missing');
      }
      if (databases.single.compression != CompressionType.none ||
          databases.single.isSymbolicLink) {
        throw const FormatException(
          'Catalog payload must use a stored archive member',
        );
      }
      if (databases.single.size != manifest['bytes']) {
        throw const FormatException('Catalog archive size mismatch');
      }
      temporary = File(
        paths.join(dir.path, '${_databaseHash(manifest)}.import.tmp'),
      );
      compressed = manifest['file'] == 'catalog.sqlite.gz'
          ? File('${temporary.path}.gz')
          : null;
      final output = OutputFileStream(compressed?.path ?? temporary.path);
      try {
        databases.single.writeContent(output);
      } finally {
        output.close();
      }
      if (compressed != null) {
        if (await compressed.length() != manifest['bytes'] ||
            await _sha256OffMain(compressed.path) != manifest['sha256']) {
          throw const FormatException(
            'Compressed catalog integrity check failed',
          );
        }
        var written = 0;
        final sink = temporary.openWrite();
        try {
          await sink.addStream(
            compressed.openRead().transform(gzip.decoder).map((chunk) {
              written += chunk.length;
              if (written > _databaseBytes(manifest)) {
                throw const FormatException(
                  'Catalog expanded beyond signed size',
                );
              }
              return chunk;
            }),
          );
          await sink.flush();
        } finally {
          await sink.close();
        }
      }
      await _verifyFile(temporary, manifest);
      await use(envelope, manifest, temporary);
    } finally {
      input.close();
      if (temporary != null && await temporary.exists()) {
        await temporary.delete();
      }
      if (compressed != null && await compressed.exists()) {
        await compressed.delete();
      }
    }
  }

  Future<File> _settle(
    Directory dir,
    Map<String, dynamic> manifest,
    File verified,
  ) async {
    final destination = File(
      paths.join(dir.path, '${_databaseHash(manifest)}.sqlite'),
    );
    // The same file may be there damaged: installing again must repair it.
    if (await destination.exists() &&
        await destination.length() == _databaseBytes(manifest) &&
        await _sha256OffMain(destination.path) == _databaseHash(manifest)) {
      await verified.delete();
    } else {
      if (await destination.exists()) await destination.delete();
      await verified.rename(destination.path);
    }
    return destination;
  }

  /// Replaces the main catalog with another complete one.
  Future<void> importArchive(String path) async {
    final dir = await _directory();
    await _unpack(path, dir, _catalog, (envelope, manifest, verified) async {
      final destination = await _settle(dir, manifest, verified);
      await _activate(dir, envelope);
      final marker = File(paths.join(dir.path, 'bundled.sha256'));
      if (!await marker.exists()) {
        final bundled = await verifyEnvelope(
          await readAsset('${assetPrefix}manifest.json'),
        );
        await marker.writeAsString(bundled['sha256'] as String, flush: true);
      }
      final previous = _database;
      _database = null;
      _activeManifest = null;
      _opening = null;
      if (previous != null) await previous.close();
      await removeOtherCatalogs(dir, destination.path);
    });
  }

  // ---- Collections: kitchens added to the main catalog ----

  Future<List<FoodCollectionDatabase>>? _collections;

  Future<Directory> _collectionsDirectory() async => Directory(
    paths.join((await _directory()).path, 'collections'),
  ).create(recursive: true);

  /// The installed collections, opened once. One that cannot be read is left
  /// out: it never stops the search in the main catalog.
  Future<List<FoodCollectionDatabase>> collections() =>
      _collections ??= _openCollections();

  Future<List<FoodCollectionDatabase>> _openCollections() async {
    final result = <FoodCollectionDatabase>[];
    try {
      final dir = await _collectionsDirectory();
      final files = [
        await for (final f in dir.list())
          if (f is File && f.path.endsWith('.json')) f,
      ]..sort((a, b) => a.path.compareTo(b.path));
      for (final file in files) {
        try {
          final manifest = await verifyEnvelope(
            await file.readAsString(),
            contract: _collection,
          );
          final id = paths.basenameWithoutExtension(file.path);
          final database = File(
            paths.join(dir.path, '${_databaseHash(manifest)}.sqlite'),
          );
          if (manifest['collection'] != id ||
              await database.length() != _databaseBytes(manifest)) {
            continue;
          }
          result.add(
            FoodCollectionDatabase(
              id,
              await openDatabase(
                database.path,
                readOnly: true,
                singleInstance: false,
              ),
            ),
          );
        } catch (_) {}
      }
    } catch (_) {}
    return result;
  }

  Future<void> _closeCollections() async {
    final open = _collections;
    _collections = null;
    if (open == null) return;
    for (final c in await open) {
      await c.database.close();
    }
  }

  /// Verified completely before it counts as installed; a cancelled or broken
  /// download leaves what was there.
  Future<void> installCollection(String path, String id) async {
    final dir = await _collectionsDirectory();
    await _unpack(path, dir, _collection, (envelope, manifest, verified) async {
      if (manifest['collection'] != id) {
        throw const FormatException('Another collection was downloaded');
      }
      await _settle(dir, manifest, verified);
      final temporary = File(paths.join(dir.path, '$id.json.tmp'));
      await temporary.writeAsString(envelope, flush: true);
      await temporary.rename(paths.join(dir.path, '$id.json'));
      await _closeCollections();
      await _removeUnusedCollections(dir);
    });
  }

  /// Frees the space. Recorded meals keep their own copy of each food.
  Future<void> removeCollection(String id) async {
    final dir = await _collectionsDirectory();
    final active = File(paths.join(dir.path, '$id.json'));
    if (await active.exists()) await active.delete();
    await _closeCollections();
    await _removeUnusedCollections(dir);
  }

  Future<void> _removeUnusedCollections(Directory dir) async {
    final files = [
      await for (final f in dir.list())
        if (f is File) f,
    ];
    final active = [
      for (final f in files)
        if (f.path.endsWith('.json')) await f.readAsString(),
    ];
    final used = <String>{};
    for (final envelope in active) {
      try {
        used.add(
          _databaseHash(await verifyEnvelope(envelope, contract: _collection)),
        );
      } catch (_) {}
    }
    for (final f in files) {
      final name = paths.basenameWithoutExtension(f.path);
      if (!f.path.endsWith('.sqlite') || used.contains(name)) continue;
      try {
        await f.delete();
      } catch (_) {}
    }
  }
}

/// SHA-256 of a large file in a background isolate, so hashing the catalog
/// (about 100 MB) never freezes the interface.
Future<String> _sha256OffMain(String path) => Isolate.run(
  () async =>
      (await hashes.sha256.bind(File(path).openRead()).first).toString(),
);
