import 'package:flutter/material.dart';
import 'package:trainforge/features/nutrition/data/own_food_photos.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/nutrition/data/food_photo_index.dart';

/// The photo file of a TACO food: the longest start of its name that has a
/// photo ("Pão, de queijo, assado" → "Pão, de queijo" before "Pão"); null
/// when there is none. Other sources (USDA, packaged products) keep the
/// icon: a generic photo could mislead.
String? foodPhotoAsset(String tacoName, {String sourceId = 'AL-TACO'}) {
  if (sourceId != 'AL-TACO') return null;
  final parts = [for (final p in tacoName.split(',')) p.trim()];
  // A shared photo would mislead here (a glass of milk is not condensed
  // milk): these use only their own photo, or keep the icon.
  final minParts =
      parts.length > 1 && _noShared.contains('${parts[0]}, ${parts[1]}')
      ? 2
      : 1;
  for (var n = parts.length; n >= minParts; n--) {
    final file = foodPhotoFiles[parts.take(n).join(', ')];
    if (file != null) return 'assets/food_photos/$file';
  }
  return null;
}

const _noShared = {'Leite, condensado', 'Leite, de coco'};

/// A small square photo of the food (200 px files from Wikimedia Commons,
/// credited in Fontes), or the group icon when there is no photo. Decoded
/// at the size shown, so a list of them stays light.
class FoodThumb extends StatelessWidget {
  final String tacoName;
  final String sourceId;
  final IconData icon;
  final double size;
  const FoodThumb({
    super.key,
    required this.tacoName,
    required this.icon,
    this.sourceId = 'AL-TACO',
    this.size = 52,
  });

  @override
  Widget build(BuildContext context) {
    final asset = foodPhotoAsset(tacoName, sourceId: sourceId);
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.tf.soft,
        borderRadius: BorderRadius.circular(size * .28),
      ),
      child: Icon(icon, size: size * .45, color: context.tf.primary),
    );
    if (asset == null) return fallback;
    final px = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .28),
      child: Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: px,
        cacheHeight: px,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

/// An own dish's picture: the photo the person took, or a plate icon.
class OwnFoodThumb extends StatelessWidget {
  final String? foodId;
  final double size;
  const OwnFoodThumb({super.key, required this.foodId, this.size = 48});

  @override
  Widget build(BuildContext context) {
    final file = foodId == null ? null : OwnFoodPhotos.fileFor(foodId!);
    final radius = BorderRadius.circular(size * .28);
    if (file == null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: context.tf.soft, borderRadius: radius),
        child: Icon(
          Icons.restaurant,
          size: size * .45,
          color: context.tf.primary,
        ),
      );
    }
    final px = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return ClipRRect(
      borderRadius: radius,
      child: Image.file(
        file,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: px,
        excludeFromSemantics: true,
      ),
    );
  }
}
