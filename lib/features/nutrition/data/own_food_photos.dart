import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Photos of the person's own dishes. They stay only on this phone (in the
/// app's documents folder): never synced, uploaded or shared. Removing the
/// app removes them.
class OwnFoodPhotos {
  OwnFoodPhotos._();

  static Directory? _dir;
  static final Set<String> _known = {};

  /// A file name that is safe for any food id ("own:abc" → "own_abc.jpg").
  static String fileName(String foodId) =>
      '${foodId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}.jpg';

  /// Lists the saved photos once; later lookups are synchronous.
  static Future<void> load() async {
    if (_dir != null) return;
    try {
      final base = await getApplicationDocumentsDirectory();
      final dir = Directory('${base.path}/own_food_photos');
      if (await dir.exists()) {
        await for (final f in dir.list()) {
          _known.add(f.uri.pathSegments.last);
        }
      }
      _dir = dir;
    } catch (_) {
      // No documents folder (tests, desktop): no photos, nothing breaks.
    }
  }

  /// The saved photo of [foodId], if any.
  static File? fileFor(String foodId) {
    final dir = _dir;
    final name = fileName(foodId);
    if (dir == null || !_known.contains(name)) return null;
    return File('${dir.path}/$name');
  }

  /// Copies the picked image next to the app's data under [foodId].
  static Future<void> save(String foodId, String sourcePath) async {
    await load();
    final dir = _dir;
    if (dir == null) return;
    await dir.create(recursive: true);
    final name = fileName(foodId);
    await File(sourcePath).copy('${dir.path}/$name');
    _known.add(name);
  }
}
