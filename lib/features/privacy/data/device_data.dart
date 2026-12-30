import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:trainforge/features/auth/data/profile_photos.dart';
import 'package:trainforge/features/legal/legal_consent_store.dart';
import 'package:trainforge/features/legal/legal_controller.dart';
import 'package:trainforge/features/nutrition/data/nutrition_local_store.dart';
import 'package:trainforge/features/nutrition/data/own_food_photos.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/shared/widgets/spotlight_tour.dart';

/// Everything this phone keeps for one account, erased with the account:
/// the diary and its key, the answers and body data, the consents, the tour
/// mark and the photos of the person's dishes. The profile picture goes in
/// `AuthController.accountErased`.
///
/// Anything new kept per account on the phone must be erased here. A failure
/// is reported (the page offers to finish the cleanup) and every step can run
/// again. The account is blocked first, and [resumeErasures] finishes what was
/// left unless everything here ran.
Future<void> eraseDeviceData(String accountId) async {
  await NutritionLocalStore.markErased(accountId);
  await _erasePhotos(accountId);
  await OnboardingController.defaultStore().write(accountId, null);
  final consents = LegalController.defaultStore();
  for (final key in accountConsentKeys) {
    await consents.write('$key.$accountId', null);
  }
  await SpotlightTour.forget(accountId);
  await NutritionLocalStore.eraseAccount(accountId);
  await NutritionLocalStore.erasureDone(accountId);
}

/// The photos are found by the diary's foods. With the diary unreadable, they
/// are the ones no other account on this phone owns; if that cannot be known
/// either, this fails instead of saying that everything was erased.
Future<void> _erasePhotos(String accountId) async {
  final List<String> foods;
  try {
    foods = await NutritionLocalStore.personalFoodIds(accountId);
  } catch (_) {
    final others = <String>[];
    for (final id in await NutritionLocalStore.accountsOnPhone()) {
      // One being erased too has no photos to keep.
      if (id != accountId && !await NutritionLocalStore.isErased(id)) {
        others.addAll(await NutritionLocalStore.personalFoodIds(id));
      }
    }
    return OwnFoodPhotos.keepOnly(others);
  }
  await OwnFoodPhotos.forget(foods);
}

/// Finishes erasures the app was closed in the middle of. One that fails does
/// not stop the others and is tried again on the next opening.
Future<void> resumeErasures() async {
  for (final id in await NutritionLocalStore.pendingErasures()) {
    try {
      await eraseDeviceData(id);
    } catch (_) {}
  }
}

/// How much this phone keeps for the account, to say what an erasure takes.
/// A null count could not be read, which is not zero.
typedef DeviceCounts = ({
  int? foodRecords,
  int? workouts,
  int? weighIns,
  int? measures,
  int? photos,
});

Future<DeviceCounts> countDeviceData(String accountId) async {
  Future<T?> tried<T>(Future<T> Function() read) async {
    try {
      return await read();
    } catch (_) {
      return null;
    }
  }

  final diary = await tried(() => NutritionLocalStore.exportDiary(accountId));
  final photos = await tried(() async {
    await OwnFoodPhotos.load();
    final foods = await NutritionLocalStore.personalFoodIds(accountId);
    return foods.where((id) => OwnFoodPhotos.fileFor(id) != null).length;
  });
  var read = false;
  final profile = await tried(() async {
    final value = await OnboardingController.defaultStore().read(accountId);
    read = true;
    return value;
  });
  int? rows(String entity) =>
      diary == null ? null : (diary[entity] as List?)?.length ?? 0;
  return (
    foodRecords: rows('entry'),
    workouts: rows('workout'),
    weighIns: read ? profile?.weighIns.length ?? 0 : null,
    measures: read ? profile?.measures.length ?? 0 : null,
    photos: photos,
  );
}

/// Everything this phone keeps for the account, in one ZIP: `dados.json`
/// (diary, answers, weight, measurements and consents) and the photos. Works
/// offline and includes what never leaves the phone.
Future<Uint8List> packDeviceData(String accountId) async {
  final consents = LegalController.defaultStore();
  final data = {
    'accountId': accountId,
    'exportedAt': DateTime.now().toUtc().toIso8601String(),
    'profile': (await OnboardingController.defaultStore().read(
      accountId,
    ))?.toJson(),
    'diary': await NutritionLocalStore.exportDiary(accountId),
    'consents': {
      for (final key in accountConsentKeys)
        key: await consents.read('$key.$accountId'),
    },
  };
  await OwnFoodPhotos.load();
  final photos = {
    for (final id in await NutritionLocalStore.personalFoodIds(accountId))
      if (OwnFoodPhotos.fileFor(id) case final file?)
        'fotos/${OwnFoodPhotos.fileName(id)}': await file.readAsBytes(),
  };
  final picture = ProfilePhotos.instance.customPath(accountId);
  if (picture != null) {
    photos['fotos/perfil.jpg'] = await File(picture).readAsBytes();
  }
  // Text and compression off the interface thread: a long diary is heavy.
  return Isolate.run(() {
    final archive = Archive();
    final text = utf8.encode(const JsonEncoder.withIndent('  ').convert(data));
    archive.addFile(ArchiveFile.bytes('dados.json', text));
    for (final photo in photos.entries) {
      archive.addFile(ArchiveFile.bytes(photo.key, photo.value));
    }
    return ZipEncoder().encodeBytes(archive);
  });
}
