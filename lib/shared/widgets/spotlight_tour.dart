import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:trainforge/core/motion/app_motion.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/shared/widgets/figma_bottom_nav.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';

/// Where a tour step points: a widget found by its [key] in the shell, or
/// one slot of the bottom bar.
class TourTarget {
  final Key key;

  /// Slot of [FigmaBottomNav.slots] inside the bar found by [key].
  final int? slot;
  const TourTarget(this.key, {this.slot});
}

class TourStep {
  final TourTarget target;
  final String titleKey, bodyKey;
  const TourStep(this.target, this.titleKey, this.bodyKey);
}

/// The first-open tour of the main screen: everything darkens except one
/// part at a time (the spotlight), with a short card that explains it.
/// It moves smoothly from step to step; with reduced motion it jumps.
class SpotlightTour extends StatefulWidget {
  /// The context whose render box is the shell's stack (targets are
  /// searched below it and measured against it).
  final BuildContext root;
  final VoidCallback onDone;
  const SpotlightTour({super.key, required this.root, required this.onDone});

  static const steps = [
    TourStep(TourTarget(ValueKey('tour-today')), 'tour1Title', 'tour1Body'),
    TourStep(TourTarget(ValueKey('nav-add')), 'tour2Title', 'tour2Body'),
    TourStep(
      TourTarget(ValueKey('nav-tabs'), slot: 3),
      'tour3Title',
      'tour3Body',
    ),
    TourStep(
      TourTarget(ValueKey('nav-tabs'), slot: 1),
      'tour4Title',
      'tour4Body',
    ),
    TourStep(
      TourTarget(ValueKey('nav-tabs'), slot: 4),
      'tour5Title',
      'tour5Body',
    ),
    TourStep(TourTarget(ValueKey('profile-avatar')), 'tour6Title', 'tour6Body'),
  ];

  // The vault is shared with the session and the diary key: the default would
  // erase all of it when a write fails.
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
  );
  static String _key(String accountId) => 'tf.tour.v1.$accountId';

  /// Whether this account still has to see the tour. Any storage failure
  /// counts as seen: the tour never blocks the app.
  static Future<bool> pending(String accountId) async {
    try {
      return await _storage.read(key: _key(accountId)) == null;
    } catch (_) {
      return false;
    }
  }

  /// Account erased on this phone.
  static Future<void> forget(String accountId) =>
      _storage.delete(key: _key(accountId));

  static Future<void> markSeen(String accountId) async {
    try {
      await _storage.write(key: _key(accountId), value: 'done');
    } catch (_) {}
  }

  @override
  State<SpotlightTour> createState() => _SpotlightTourState();
}

class _SpotlightTourState extends State<SpotlightTour> {
  int index = 0;
  Rect? hole;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  Element? _find(Key key) {
    Element? found;
    void visit(Element e) {
      if (found != null) return;
      if (e.widget.key == key) {
        found = e;
        return;
      }
      e.visitChildren(visit);
    }

    (widget.root as Element).visitChildren(visit);
    return found;
  }

  void _measure() {
    if (!mounted) return;
    final stack = widget.root.findRenderObject();
    final target = SpotlightTour.steps[index].target;
    final box = _find(target.key)?.findRenderObject();
    Rect? r;
    if (stack is RenderBox && box is RenderBox && box.attached) {
      final a = box.localToGlobal(Offset.zero, ancestor: stack);
      final b = box.localToGlobal(
        box.size.bottomRight(Offset.zero),
        ancestor: stack,
      );
      r = Rect.fromPoints(a, b);
      if (target.slot != null) {
        final n = FigmaBottomNav.slots.length;
        final w = r.width / n;
        r = Rect.fromLTWH(r.left + w * target.slot!, r.top, w, r.height);
      }
      r = r.inflate(6);
    }
    setState(() => hole = r);
  }

  void _go(int to) {
    if (to >= SpotlightTour.steps.length) {
      widget.onDone();
      return;
    }
    setState(() => index = to.clamp(0, SpotlightTour.steps.length - 1));
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final still = AppMotion.reduced(context);
    final step = SpotlightTour.steps[index];
    final last = index == SpotlightTour.steps.length - 1;
    final move = still ? Duration.zero : const Duration(milliseconds: 380);
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final h = hole;
        // The card sits below a target in the top half, above one lower down.
        final below = h == null || h.center.dy < size.height / 2;
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: still ? Duration.zero : const Duration(milliseconds: 260),
          builder: (context, fade, child) =>
              Opacity(opacity: fade, child: child),
          child: Stack(
            children: [
              // Blocks touches to the page while the tour is open.
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {},
                  child: TweenAnimationBuilder<Rect?>(
                    // No target (not measured yet, or missing): an empty
                    // hole in the middle, so the dark layer stays whole.
                    tween: RectTween(
                      end:
                          h ??
                          Rect.fromCenter(
                            center: size.center(Offset.zero),
                            width: 0,
                            height: 0,
                          ),
                    ),
                    duration: move,
                    curve: Curves.easeInOutCubic,
                    builder: (context, r, _) => CustomPaint(
                      size: size,
                      painter: _Dim(hole: r, ring: context.tf.accent),
                    ),
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: move,
                curve: Curves.easeInOutCubic,
                left: 16,
                right: 16,
                top: below ? (h?.bottom ?? size.height * .25) + 14 : null,
                bottom: below ? null : size.height - h.top + 14,
                child: _Card(
                  count: '${index + 1} / ${SpotlightTour.steps.length}',
                  title: l(step.titleKey),
                  body: l(step.bodyKey),
                  back: index == 0 ? null : () => _go(index - 1),
                  next: () => _go(index + 1),
                  nextLabel: l(last ? 'tourStart' : 'tourNext'),
                  skip: widget.onDone,
                  skipLabel: l('tourSkip'),
                  backLabel: l('tourBack'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Dim extends CustomPainter {
  final Rect? hole;
  final Color ring;
  _Dim({required this.hole, required this.ring});
  @override
  void paint(Canvas canvas, Size size) {
    final all = Path()..addRect(Offset.zero & size);
    final paint = Paint()..color = const Color(0xb8142f2c);
    if (hole == null || hole!.width < 2) {
      canvas.drawPath(all, paint);
      return;
    }
    final r = RRect.fromRectAndRadius(
      hole!,
      Radius.circular(
        hole!.shortestSide / 2 > 24 ? 24 : hole!.shortestSide / 2,
      ),
    );
    canvas.drawPath(
      Path.combine(PathOperation.difference, all, Path()..addRRect(r)),
      paint,
    );
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = ring,
    );
  }

  @override
  bool shouldRepaint(_Dim old) => old.hole != hole || old.ring != ring;
}

class _Card extends StatelessWidget {
  final String count, title, body, nextLabel, skipLabel, backLabel;
  final VoidCallback? back;
  final VoidCallback next, skip;
  const _Card({
    required this.count,
    required this.title,
    required this.body,
    required this.next,
    required this.nextLabel,
    required this.skip,
    required this.skipLabel,
    required this.backLabel,
    this.back,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Material(
      color: context.tf.surface,
      elevation: 12,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: context.tf.soft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    count,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: context.tf.primary,
                    ),
                  ),
                ),
                const Spacer(),
                TextButton(onPressed: skip, child: Text(skipLabel)),
              ],
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              body,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: context.tf.muted,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                if (back != null)
                  OutlinedButton(onPressed: back, child: Text(backLabel)),
                FilledButton(onPressed: next, child: Text(nextLabel)),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
