import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trainforge/features/food_reference/data/catalog_installer.dart';
import 'package:trainforge/features/legal/legal_consent_store.dart';
import 'package:trainforge/features/legal/legal_controller.dart';
import 'package:trainforge/features/nutrition/data/nutrition_local_store.dart';
import 'package:trainforge/features/nutrition/data/own_food_photos.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/features/privacy/data/device_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  const mine = '11111111-1111-4111-8111-111111111111';
  const other = '22222222-2222-4222-8222-222222222222';
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('trainforge-device-data-');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async {
            final dir = Directory('${root.path}/${call.method}');
            await dir.create(recursive: true);
            return dir.path;
          },
        );
    OnboardingController.defaultStore = SecureOnboardingStore.new;
    LegalController.defaultStore = SecureLegalConsentStore.new;
  });
  tearDown(() async {
    if (root.path.startsWith(Directory.systemTemp.path)) {
      await root.delete(recursive: true);
    }
  });

  test('erasing an account leaves nothing of it on the phone', () async {
    FlutterSecureStorage.setMockInitialValues({
      for (final id in [mine, other]) ...{
        'trainforge.onboarding.v1.$id': '{"weightKg":70}',
        'trainforge.legal.v1.accepted.$id': '{}',
        'trainforge.legal.v1.health.$id': '{"decision":"granted"}',
        'trainforge.legal.v1.pending.$id': '{"items":[]}',
        'trainforge.nutrition.key.$id': 'key',
        'tf.tour.v1.$id': 'done',
      },
    });
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: false,
        onCreate: (db, _) => NutritionLocalStore.createSchema(db),
      ),
    );
    final store = NutritionLocalStore(
      accountId: mine,
      currentAccountId: () => mine,
      databaseOpener: () async => db,
    );
    await NutritionLocalStore.put(await store.open(), 'food', 'own:minha', {
      'versionId': 'v',
    });
    final picked = File('${root.path}/getTemporaryDirectory/picked.jpg');
    for (final food in ['own:minha', 'own:de-outra-conta']) {
      await picked.create(recursive: true);
      await OwnFoodPhotos.save(food, picked.path);
      expect(await picked.exists(), isFalse, reason: 'the cache copy goes');
    }

    await eraseDeviceData(mine);

    final left = await const FlutterSecureStorage().readAll();
    expect(left.keys.where((k) => k.contains(mine)), [
      // The mark that keeps an erased account from opening offline.
      'trainforge.nutrition.erased.$mine',
    ]);
    expect(left.keys.where((k) => k.contains(other)).length, 6);
    expect(OwnFoodPhotos.fileFor('own:minha'), isNull);
    expect(OwnFoodPhotos.fileFor('own:de-outra-conta')!.existsSync(), isTrue);
    expect(
      Directory('${root.path}/getApplicationDocumentsDirectory')
          .listSync(recursive: true)
          .whereType<File>()
          .map((f) => f.uri.pathSegments.last),
      ['own_de-outra-conta.jpg'],
    );
    await eraseDeviceData(mine); // a retry finds nothing and does not fail
  });

  /// Two accounts with a diary file on the phone, and one photo that belongs
  /// to a food of [other].
  Future<List<File>> twoDiaries() async {
    final support = Directory('${root.path}/getApplicationSupportDirectory')
      ..createSync(recursive: true);
    return [
      for (final id in [mine, other])
        File('${support.path}/nutrition-$id.sqlite')..writeAsStringSync('x'),
    ];
  }

  test('an unreadable diary blocks the account and says so', () async {
    // Neither key is on the phone: nobody can tell whose photos these are.
    FlutterSecureStorage.setMockInitialValues({
      'trainforge.legal.v1.health.$mine': '{"decision":"granted"}',
    });
    final diaries = await twoDiaries();
    await expectLater(packDeviceData(mine), throwsStateError);
    await expectLater(eraseDeviceData(mine), throwsStateError);
    expect(
      await const FlutterSecureStorage().read(
        key: 'trainforge.nutrition.erased.$mine',
      ),
      'true',
      reason: 'blocked before anything can fail',
    );
    expect(diaries.first.existsSync(), isTrue, reason: 'still to be finished');

    // Both being erased: neither waits for the other, and nobody owns this.
    final picked = File('${root.path}/getTemporaryDirectory/picked.jpg');
    await picked.create(recursive: true);
    await OwnFoodPhotos.save('own:orfa', picked.path);
    await NutritionLocalStore.markErased(other);
    await resumeErasures();
    expect(diaries.where((f) => f.existsSync()), isEmpty);
    expect(OwnFoodPhotos.fileFor('own:orfa'), isNull);
    expect(await NutritionLocalStore.pendingErasures(), isEmpty);
    expect(await NutritionLocalStore.isErased(mine), isTrue);
  });

  test('an erasure cut short is finished on the next opening', () async {
    FlutterSecureStorage.setMockInitialValues({
      'trainforge.nutrition.erased.$mine': 'true',
      'trainforge.legal.v1.health.$mine': '{"decision":"granted"}',
      'trainforge.legal.v1.health.$other': '{"decision":"granted"}',
    });
    // No diary file at all: the mark alone says what is left.
    for (final file in await twoDiaries()) {
      file.deleteSync();
    }
    final picked = File('${root.path}/getTemporaryDirectory/picked.jpg');
    await picked.create(recursive: true);
    await OwnFoodPhotos.save('own:orfa', picked.path);

    await resumeErasures();

    final left = await const FlutterSecureStorage().readAll();
    expect(left.keys.toSet(), {
      'trainforge.nutrition.erased.$mine',
      'trainforge.legal.v1.health.$other',
    });
  });

  test('a new catalog does not leave the old one behind', () async {
    final dir = Directory('${root.path}/food_catalog')..createSync();
    final names = [
      '${'a' * 64}.sqlite',
      '${'b' * 64}.sqlite',
      'active.json',
      'bundled.sha256',
    ];
    for (final name in names) {
      File('${dir.path}/$name').writeAsStringSync('x');
    }
    await CatalogInstaller.removeOtherCatalogs(dir, '${dir.path}/${names[1]}');
    expect(
      dir.listSync().map((f) => f.uri.pathSegments.last).toSet(),
      names.skip(1).toSet(),
    );
  });
}
