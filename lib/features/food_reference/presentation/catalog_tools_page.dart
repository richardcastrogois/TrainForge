import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as paths;
import 'package:path_provider/path_provider.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';

import '../../../core/config/app_config.dart';
import '../../nutrition/presentation/food_offline_labels.dart';
import '../data/catalog_installer.dart';

/// A kitchen: signed foods that add to the Brazil catalog of the app, published
/// as GitHub Release assets (tools/food_collections.py).
class FoodCollection {
  final String id, photo;
  final int megabytes;
  const FoodCollection(this.id, this.photo, this.megabytes);
  String get file => 'trainforge-collection-$id.zip';
}

const foodCollections = [
  FoodCollection('arabian', 'quibe', 6),
  FoodCollection('japanese', 'yakisoba', 6),
  FoodCollection('italian', 'lasanha', 5),
  FoodCollection('portuguese', 'bacalhau', 6),
  FoodCollection('american', 'hamburguer', 7),
];

class CatalogToolsPage extends StatefulWidget {
  final CatalogInstaller installer;
  final Dio? downloader;

  /// Tests keep the downloaded file in a folder of theirs.
  final Future<Directory> Function() temporary;
  const CatalogToolsPage({
    super.key,
    required this.installer,
    this.downloader,
    this.temporary = getTemporaryDirectory,
  });
  @override
  State<CatalogToolsPage> createState() => _CatalogToolsPageState();
}

class _CatalogToolsPageState extends State<CatalogToolsPage> {
  static const _brazil = 'brazil';
  bool brazilReady = false;
  Set<String> installed = {};
  String? message;

  /// What is being prepared, downloaded or removed: [_brazil], a collection or
  /// 'import'. One at a time.
  String? active;

  /// Download progress 0..1; null while checking and installing.
  double? progress;
  CancelToken? cancel;

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void dispose() {
    cancel?.cancel();
    super.dispose();
  }

  Future<void> _read() async {
    final added = {for (final c in await widget.installer.collections()) c.id};
    if (mounted) setState(() => installed = added);
    try {
      await widget.installer.manifest();
      if (mounted) setState(() => brazilReady = true);
    } catch (_) {
      // Its card offers to prepare it again.
    }
  }

  /// Runs [work] as the only one, and says how it ended.
  Future<void> _run(String id, Future<String?> Function() work) async {
    if (active != null) return;
    setState(() {
      active = id;
      message = null;
      progress = null;
    });
    String? result;
    try {
      result = await work();
    } on DioException catch (error) {
      result = CancelToken.isCancel(error)
          ? 'downloadCanceled'
          : 'downloadFailure';
    } catch (_) {
      result = 'importFailure';
    }
    await _read();
    if (!mounted) return;
    setState(() {
      active = null;
      progress = null;
      message = result == null ? null : foodOfflineLabel(context, result);
    });
  }

  Future<String?> _download(FoodCollection collection) async {
    final file = File(
      paths.join((await widget.temporary()).path, collection.file),
    );
    final token = cancel = CancelToken();
    try {
      if (mounted) setState(() => progress = 0);
      // Public static file; the signed manifest inside is verified on install.
      await (widget.downloader ?? Dio()).download(
        Uri.parse(
          AppConfig.catalogPacksUrl,
        ).resolve(collection.file).toString(),
        file.path,
        cancelToken: token,
        options: Options(receiveTimeout: const Duration(minutes: 20)),
        onReceiveProgress: (received, total) {
          if (!mounted || total <= 0) return;
          // Whole percents: a redraw for each block received would be wasted.
          final next = (received / total * 100).floor() / 100;
          if (next != progress) setState(() => progress = next);
        },
      );
      if (mounted) setState(() => progress = null);
      await widget.installer.installCollection(file.path, collection.id);
      return 'kitchenReady';
    } finally {
      cancel = null;
      if (await file.exists()) await file.delete();
    }
  }

  Future<String?> _import() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip', 'tfcat'],
    );
    final path = result.isEmpty ? null : result.single.path;
    if (path == null) return null;
    await widget.installer.importArchive(path);
    return 'imported';
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => foodOfflineLabel(context, k);
    final cards = [
      _Kitchen(
        photo: 'feijao_tropeiro_mineiro',
        title: l('kitchen_brazilian'),
        hint: l('kitchenHint_brazilian'),
        action: brazilReady
            ? _Done(label: l('ready'))
            : active == _brazil
            ? _Progress(value: null, label: l('verifying'))
            : _Get(
                icon: Icons.refresh,
                label: l('prepare'),
                semantics: l('prepareBundled'),
                onTap: active != null
                    ? null
                    : () => _run(_brazil, () async {
                        await widget.installer.manifest();
                        return null;
                      }),
              ),
      ),
      for (final c in foodCollections)
        _Kitchen(
          photo: c.photo,
          title: l('kitchen_${c.id}'),
          hint: l('kitchenHint_${c.id}'),
          action: active == c.id
              ? _Progress(
                  value: progress,
                  label: progress == null ? l('verifying') : l('cancel'),
                  onTap: cancel == null || progress == null
                      ? null
                      : () => cancel?.cancel(),
                )
              : installed.contains(c.id)
              ? _Done(
                  label: l('ready'),
                  remove: l('removeKitchen'),
                  onRemove: active != null
                      ? null
                      : () => _run(c.id, () async {
                          await widget.installer.removeCollection(c.id);
                          return 'kitchenRemoved';
                        }),
                )
              : _Get(
                  icon: Icons.download,
                  label: l('getMb').replaceAll('{mb}', '${c.megabytes}'),
                  semantics:
                      '${l('kitchen_${c.id}')}: ${l('getMb').replaceAll('{mb}', '${c.megabytes}')}',
                  onTap: active != null
                      ? null
                      : () => _run(c.id, () => _download(c)),
                ),
        ),
    ];
    return FigmaRouteFrame(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        children: [
          FigmaPageHeading(title: l('kitchens'), subtitle: l('kitchensHint')),
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(liveRegion: true, child: Text(message!)),
            ),
          // Two columns; one when the text is large or the screen is narrow.
          LayoutBuilder(
            builder: (context, box) {
              final single =
                  box.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(10) > 14;
              return Column(
                spacing: 12,
                children: [
                  for (var i = 0; i < cards.length; i += single ? 1 : 2)
                    if (single)
                      cards[i]
                    else
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 12,
                          children: [
                            Expanded(child: cards[i]),
                            Expanded(
                              child: i + 1 < cards.length
                                  ? cards[i + 1]
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Text(
            l('kitchensNotice'),
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: context.tf.muted,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: active != null ? null : () => _run('import', _import),
              icon: const Icon(Icons.folder_open),
              label: Text(l('import')),
            ),
          ),
        ],
      ),
    );
  }
}

class _Kitchen extends StatelessWidget {
  final String photo, title, hint;
  final Widget action;
  const _Kitchen({
    required this.photo,
    required this.title,
    required this.hint,
    required this.action,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(8),
    decoration: ShapeDecoration(
      color: context.tf.surface,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22)),
    ),
    // The actions of a row line up at the bottom.
    child: Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 1.55,
                child: Image.asset(
                  'assets/food_photos/$photo.jpg',
                  fit: BoxFit.cover,
                  cacheWidth: 400,
                  excludeFromSemantics: true,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    hint,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.3,
                      color: context.tf.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        action,
      ],
    ),
  );
}

const _actionHeight = 48.0;
final _actionShape = RoundedSuperellipseBorder(
  borderRadius: BorderRadius.circular(16),
);

class _Get extends StatelessWidget {
  final IconData icon;
  final String label, semantics;
  final VoidCallback? onTap;
  const _Get({
    required this.icon,
    required this.label,
    required this.semantics,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: semantics,
    excludeSemantics: true,
    onTap: onTap,
    child: FilledButton.icon(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, _actionHeight),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        shape: _actionShape,
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 20),
      label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
    ),
  );
}

/// The button fills while the download runs; a tap cancels it.
class _Progress extends StatelessWidget {
  final double? value;
  final String label;
  final VoidCallback? onTap;
  const _Progress({required this.value, required this.label, this.onTap});
  @override
  Widget build(BuildContext context) {
    final percent = value == null ? null : '${(value! * 100).round()}%';
    return Semantics(
      button: onTap != null,
      liveRegion: value == null,
      label: percent == null ? label : '$percent, $label',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: context.tf.soft,
        shape: _actionShape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: _actionHeight,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: LinearProgressIndicator(
                    value: value,
                    color: context.tf.accent,
                    backgroundColor: context.tf.soft,
                  ),
                ),
                if (percent == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        foodOfflineLabel(context, 'checking'),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: context.tf.ink,
                        ),
                      ),
                    ),
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      Text(
                        percent,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: context.tf.ink,
                        ),
                      ),
                      Icon(Icons.close, size: 18, color: context.tf.ink),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Done extends StatelessWidget {
  final String label;
  final String? remove;
  final VoidCallback? onRemove;
  const _Done({required this.label, this.remove, this.onRemove});
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: _actionHeight),
    decoration: ShapeDecoration(color: context.tf.soft, shape: _actionShape),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(width: 8),
        Icon(Icons.check, size: 20, color: context.tf.primary),
        const SizedBox(width: 6),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: context.tf.primary,
              ),
            ),
          ),
        ),
        if (remove != null)
          IconButton(
            tooltip: remove,
            onPressed: onRemove,
            icon: Icon(Icons.delete_outline, size: 20, color: context.tf.muted),
          )
        else
          const SizedBox(width: 8),
      ],
    ),
  );
}
