import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:trainforge/core/l10n/localized_context.dart';
import 'package:trainforge/features/food_reference/data/food_photo_classifier.dart';
import 'package:trainforge/features/food_reference/data/food_voice_matcher.dart';
import 'package:trainforge/features/food_reference/data/local_food_repository.dart';
import 'package:trainforge/features/food_reference/domain/food_reference.dart';
import 'package:trainforge/features/food_reference/presentation/barcode_scanner_page.dart';
import 'package:trainforge/features/food_reference/presentation/food_labels.dart';
import 'package:trainforge/features/food_reference/presentation/food_page.dart';

import '../data/offline_nutrition_repository.dart';
import '../domain/nutrition.dart';
import 'food_offline_labels.dart';
import 'nutrition_forms.dart';
import 'voice_meal_page.dart';

/// The ways to say which food it was: searching, speaking, a photo or the
/// package code. The plate and the diary use the same ones; each decides
/// what to do with the food. The amount is always given by the person.
class FoodCapture {
  final OfflineNutritionRepository repository;
  final FoodPhotoClassifier classifier;

  /// Returns the path of a photo the app may read and delete, or null.
  final Future<String?> Function(ImageSource source)? pickPhoto;

  /// Returns the spoken sentence, or null; injectable for tests.
  final Future<String?> Function(BuildContext context, List<String> vocabulary)?
  listenVoice;
  FoodCapture({
    required this.repository,
    FoodPhotoClassifier? classifier,
    this.pickPhoto,
    this.listenVoice,
  }) : classifier = classifier ?? FoodPhotoClassifier();

  static Future<FoodReference?> search(BuildContext context) =>
      Navigator.push<FoodReference>(
        context,
        MaterialPageRoute(
          builder: (_) => const FoodPage(selectForConsumption: true),
        ),
      );

  static void _say(BuildContext context, String key) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(foodOfflineLabel(context, key))));

  /// The food with this package code; without one, offers to register it.
  Future<FoodReference?> scan(BuildContext context) async {
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const BarcodeScannerPage()),
    );
    if (code == null || !context.mounted) return null;
    try {
      final found = await repository.catalog.barcode(code);
      final normalized = LocalFoodRepository.normalizedBarcode(code);
      for (final food in await repository.store.resources('food')) {
        if ((food['barcodes'] as List? ?? []).any(
          (v) =>
              LocalFoodRepository.normalizedBarcode(v as String) == normalized,
        )) {
          found.add(asFood(food));
        }
      }
      if (!context.mounted) return null;
      if (found.isEmpty) return await _register(context, code);
      if (found.length == 1) return found.single;
      return await showDialog<FoodReference>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(foodOfflineLabel(context, 'scan')),
          children: [
            for (final f in found)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, f),
                child: Text(
                  '${f.localizedName(context)}${f.brand == null ? '' : ' · ${f.brand}'}',
                ),
              ),
          ],
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.queryUnavailable)));
      }
      return null;
    }
  }

  /// The food registered for an unknown code, ready to be used; or null.
  Future<FoodReference?> _register(BuildContext context, String code) async {
    final create = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(foodOfflineLabel(context, 'notFound')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(foodOfflineLabel(context, 'manual')),
          ),
        ],
      ),
    );
    if (create != true || !context.mounted) return null;
    final created = await Navigator.push<Json>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            OwnFoodFormPage(repository: repository, initialBarcode: code),
      ),
    );
    return created == null ? null : asFood(created);
  }

  static Future<String?> _pick(ImageSource source) async {
    final image = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 90,
    );
    return image?.path;
  }

  /// Photo → up to 5 catalog foods; the person picks one.
  Future<FoodReference?> photo(
    BuildContext context, {
    ValueChanged<bool>? onBusy,
  }) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: Text(foodOfflineLabel(context, 'photoCamera')),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(foodOfflineLabel(context, 'photoGallery')),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !context.mounted) return null;
    String? path;
    try {
      path = await (pickPhoto ?? _pick)(source);
    } catch (_) {
      if (context.mounted) _say(context, 'photoUnavailable');
      return null;
    }
    if (path == null) return null;
    onBusy?.call(true);
    final foods = <FoodReference>[];
    var failed = false;
    try {
      for (final suggestion in await classifier.suggest(path)) {
        final food = await repository.catalog.photoFood(
          suggestion.food.foodId,
          suggestion.food.versionId,
        );
        if (food != null) foods.add(food);
      }
    } catch (_) {
      failed = true;
    } finally {
      // The photo is never stored: it only feeds this analysis.
      try {
        await File(path).delete();
      } catch (_) {}
      onBusy?.call(false);
    }
    if (!context.mounted) return null;
    if (failed) {
      _say(context, 'photoUnavailable');
      return null;
    }
    const searchOther = Object();
    final selected = await showDialog<Object>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(
          foodOfflineLabel(
            context,
            foods.isEmpty ? 'photoNone' : 'photoSuggestions',
          ),
        ),
        children: [
          if (foods.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(foodOfflineLabel(context, 'photoHint')),
            ),
          for (final food in foods)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, food),
              child: Text(food.localizedName(context)),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, searchOther),
            child: Text(foodOfflineLabel(context, 'photoSearch')),
          ),
        ],
      ),
    );
    if (selected is FoodReference) return selected;
    if (identical(selected, searchOther) && context.mounted) {
      return search(context);
    }
    return null;
  }

  /// Voice → known foods (same 370 as the photo model) or a catalog search
  /// per item. [record] asks the amount and keeps the food; true when kept.
  Future<void> voice(
    BuildContext context, {
    required Future<bool> Function(FoodReference food) record,
    ValueChanged<bool>? onBusy,
  }) async {
    final locale = foodContentLocale(context);
    final List<FoodPhotoClass> known;
    try {
      known = await classifier.classes();
    } catch (_) {
      if (context.mounted) _say(context, 'voiceUnavailable');
      return;
    }
    if (!context.mounted) return;
    final listen =
        listenVoice ??
        (context, vocabulary) => listenForMeal(context, vocabulary: vocabulary);
    final sentence = await listen(context, [for (final c in known) c.name]);
    if (sentence == null || !context.mounted) return;
    onBusy?.call(true);
    final items = <VoiceMealItem>[];
    try {
      for (final heard in FoodVoiceMatcher(known).match(sentence)) {
        final options = <FoodReference>[];
        for (final c in heard.candidates) {
          final food = await repository.catalog.photoFood(
            c.foodId,
            c.versionId,
          );
          if (food != null && !options.any((o) => o.id == food.id)) {
            options.add(food);
          }
        }
        if (options.isEmpty) {
          try {
            final page = await repository.catalog.localizedList(
              locale: locale,
              q: heard.heard,
            );
            options.addAll(page.items.take(3));
          } catch (_) {}
        }
        items.add(VoiceMealItem(heard.heard, options));
      }
    } finally {
      onBusy?.call(false);
    }
    if (!context.mounted) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (page) => VoiceMealPage(
          sentence: sentence,
          items: items,
          record: record,
          searchByName: () async {
            final food = await search(page);
            if (food != null) await record(food);
          },
        ),
      ),
    );
  }
}
