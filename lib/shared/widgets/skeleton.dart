import 'dart:async';

import 'package:flutter/material.dart';
import 'package:trainforge/core/motion/app_motion.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';

/// Loading placeholder in the shape of the content that is coming.
///
/// It stays invisible for [delay]: on a good connection the data arrives
/// first and the person never sees it. Only a slow or failing load shows
/// the grey shapes, which pulse softly (still when motion is reduced).
/// Screen readers hear [label] once, as a live region.
class Skeleton extends StatefulWidget {
  final String label;
  final Widget child;
  final Duration delay;
  const Skeleton({
    super.key,
    required this.label,
    required this.child,
    this.delay = const Duration(milliseconds: 400),
  });

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    lowerBound: .55,
  );
  Timer? wait;
  bool shown = false;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      shown = true;
    } else {
      wait = Timer(widget.delay, () {
        if (mounted) setState(() => shown = true);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      pulse
        ..stop()
        ..value = 1;
    } else if (!pulse.isAnimating) {
      pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    wait?.cancel();
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    liveRegion: true,
    child: ExcludeSemantics(
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: AppMotion.reduced(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        child: RepaintBoundary(
          child: FadeTransition(opacity: pulse, child: widget.child),
        ),
      ),
    ),
  );
}

/// One grey shape of a skeleton. Without [width] it fills the line.
class SkeletonBlock extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  const SkeletonBlock({
    super.key,
    this.width,
    this.height = 12,
    this.radius = 6,
  });
  const SkeletonBlock.circle({super.key, required double size})
    : width = size,
      height = size,
      radius = size / 2;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: context.tf.soft,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// A card of the app's shape with a title and a few text lines.
class SkeletonCard extends StatelessWidget {
  final int lines;
  final double? height;
  const SkeletonCard({super.key, this.lines = 2, this.height});

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: context.tf.surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: context.tf.soft),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SkeletonBlock(width: 120, height: 16, radius: 8),
        for (var i = 0; i < lines; i++) ...[
          const SizedBox(height: 10),
          FractionallySizedBox(
            widthFactor: i == lines - 1 ? .6 : 1,
            child: const SkeletonBlock(),
          ),
        ],
      ],
    ),
  );
}

/// A row of a list: picture, name and a detail line.
class SkeletonRow extends StatelessWidget {
  const SkeletonRow({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        SkeletonBlock(width: 44, height: 44, radius: 12),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FractionallySizedBox(
                widthFactor: .7,
                child: SkeletonBlock(height: 14),
              ),
              SizedBox(height: 8),
              FractionallySizedBox(
                widthFactor: .4,
                child: SkeletonBlock(height: 10),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// A list of [rows] rows, for catalogs, foods and records.
class SkeletonList extends StatelessWidget {
  final String label;
  final int rows;
  const SkeletonList({super.key, required this.label, this.rows = 5});
  @override
  Widget build(BuildContext context) => Skeleton(
    label: label,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (var i = 0; i < rows; i++) const SkeletonRow()],
    ),
  );
}

/// Lines of running text, for legal pages and long explanations.
class SkeletonText extends StatelessWidget {
  final String label;
  final int lines;
  const SkeletonText({super.key, required this.label, this.lines = 8});
  @override
  Widget build(BuildContext context) => Skeleton(
    label: label,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SkeletonBlock(width: 180, height: 20, radius: 8),
        for (var i = 0; i < lines; i++) ...[
          const SizedBox(height: 10),
          FractionallySizedBox(
            widthFactor: i % 4 == 3 ? .55 : 1,
            child: const SkeletonBlock(),
          ),
        ],
      ],
    ),
  );
}

/// A whole page of cards, for screens that load all their content at once.
class SkeletonPage extends StatelessWidget {
  final String label;
  final int cards;
  final bool title;
  const SkeletonPage({
    super.key,
    required this.label,
    this.cards = 3,
    this.title = true,
  });
  @override
  Widget build(BuildContext context) => Skeleton(
    label: label,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title) ...[
          const SkeletonBlock(width: 160, height: 22, radius: 8),
          const SizedBox(height: 16),
        ],
        for (var i = 0; i < cards; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          SkeletonCard(lines: i == 0 ? 3 : 2),
        ],
      ],
    ),
  );
}

/// Content that takes a skeleton's place: it fades in and rises a few
/// pixels once, when it first appears, so the change reads as natural.
/// Give it a key that changes when the data arrives to replay it.
class SkeletonFadeIn extends StatefulWidget {
  final Widget child;
  const SkeletonFadeIn({super.key, required this.child});
  @override
  State<SkeletonFadeIn> createState() => _SkeletonFadeInState();
}

class _SkeletonFadeInState extends State<SkeletonFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController show = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      show.value = 1;
    } else if (show.value == 0 && !show.isAnimating) {
      show.forward();
    }
  }

  @override
  void dispose() {
    show.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = show.drive(CurveTween(curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: curved.drive(
          Tween(begin: const Offset(0, .03), end: Offset.zero),
        ),
        child: widget.child,
      ),
    );
  }
}
