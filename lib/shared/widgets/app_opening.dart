import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:trainforge/core/motion/app_motion.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/auth/presentation/widgets/entry_scene.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';

/// The opening over the main screen, the first time it shows after the app
/// starts (approved sketch "A+D", saída 1):
///
/// 1. 2 s of the brand opening: TF beating, product icons lighting in
///    waves, "Preparando o app…". The main screen is built underneath, so
///    its slow first frame (about 2 s after installing) happens behind it.
/// 2. 0,8 s: the icons fade, the green lightens to the app background and
///    the TF flies, shrinking, to the logo of the header; the skeleton of
///    the home appears around it.
/// 3. The skeleton stays until the screen under it has been drawn.
/// 4. Each skeleton block fades away in turn (0,1 s apart), uncovering the
///    real component in the same place.
///
/// With reduced motion: the opening, then a plain cut.
class AppOpening extends StatefulWidget {
  final Widget child;
  final String label;
  const AppOpening({super.key, required this.child, required this.label});

  /// Once per app run: later visits to the shell open directly.
  static bool shown = false;

  @override
  State<AppOpening> createState() => _AppOpeningState();
}

class _AppOpeningState extends State<AppOpening> with TickerProviderStateMixin {
  static const hold = Duration(milliseconds: 2000);
  // Widget tests turn ambient motion off: no opening (no timers) there.
  late final bool active = !AppOpening.shown && AppMotion.ambient;
  late final beat = AnimationController(
    vsync: this,
    duration: EntryTimeline.beat,
  );
  late final pass = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  late final out = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool drawn = false, held = false, done = false;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    if (!active) return;
    AppOpening.shown = true;
    beat.repeat();
    timer = Timer(hold, () {
      held = true;
      _next();
    });
    // The first frame with the screen underneath (the slow one) is over.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        drawn = true;
        _next();
      });
    });
  }

  Future<void> _next() async {
    if (!mounted || !held) return;
    final still = AppMotion.reduced(context);
    if (pass.value == 0 && !pass.isAnimating) {
      if (still) {
        pass.value = 1;
      } else {
        await pass.forward();
      }
    }
    if (!mounted || !drawn || out.isAnimating || out.value > 0) return;
    beat.stop();
    if (still) {
      out.value = 1;
    } else {
      await out.forward();
    }
    if (mounted) setState(() => done = true);
  }

  @override
  void dispose() {
    timer?.cancel();
    // The controllers are lazy: never created when the opening did not run.
    if (active) {
      beat.dispose();
      pass.dispose();
      out.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!active) return widget.child;
    // The child keeps its place in this Stack after the opening ends:
    // returning it bare would move it in the tree and rebuild the whole
    // shell (state, tabs and the day's data) about 4 s after opening.
    return Stack(
      children: [
        widget.child,
        if (!done)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: Listenable.merge([beat, pass, out]),
              builder: (context, _) => _Overlay(
                beat: beat.value,
                pass: Curves.easeInOutCubic.transform(pass.value),
                out: out.value,
                label: widget.label,
              ),
            ),
          ),
      ],
    );
  }
}

class _Overlay extends StatelessWidget {
  final double beat, pass, out;
  final String label;
  const _Overlay({
    required this.beat,
    required this.pass,
    required this.out,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top;
    final bg = Color.lerp(TrainForgeTheme.canvas, context.tf.background, pass)!;
    // From the centre (124 px, deep tile) to the header logo (34 px).
    final from = size.center(Offset.zero);
    final to = Offset(24 + 17, top + 22 + 24);
    final markCenter = Offset.lerp(from, to, pass)!;
    final markSize = lerpDouble(124, 34, pass)!;
    final beatScale = pass > 0
        ? 1.0
        : 1 +
              .06 *
                  Curves.easeOut.transform(
                    (1 - (beat * 4 - 1).abs()).clamp(0.0, 1.0),
                  );
    final skeleton = pass;
    return IgnorePointer(
      ignoring: out > .6,
      child: Stack(
        children: [
          // Background: green to the app's own, then away block by block.
          Positioned.fill(
            child: Opacity(
              opacity: (1 - _stagger(out, 0)).clamp(0.0, 1.0),
              child: ColoredBox(color: bg),
            ),
          ),
          if (pass < 1)
            Positioned.fill(
              child: Opacity(
                opacity: 1 - pass,
                child: CustomPaint(
                  painter: EntryBackdropPainter(
                    t: 0,
                    beat: beat,
                    gridOpacity: 1,
                    markCenter: markCenter,
                    markSize: markSize,
                  ),
                ),
              ),
            ),
          if (skeleton > 0) ..._blocks(context, size, top, skeleton),
          // The label under the mark, only during the opening.
          if (pass < 1)
            Positioned(
              left: 24,
              right: 24,
              bottom: 64 + MediaQuery.paddingOf(context).bottom,
              child: Opacity(
                opacity: 1 - pass,
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontFamilyFallback: ['Inter'],
                      fontSize: 21,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          // The TF: beats, then flies to the header logo and melts into it.
          Positioned(
            left: markCenter.dx - markSize / 2,
            top: markCenter.dy - markSize / 2,
            child: Opacity(
              opacity: (1 - _stagger(out, 0) * 2).clamp(0.0, 1.0),
              child: Transform.scale(
                scale: beatScale,
                child: TrainForgeMark(
                  size: markSize,
                  background: Color.lerp(
                    TrainForgeTheme.deep,
                    TrainForgeTheme.primary,
                    pass,
                  )!,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 0..1 fade of block [i] inside the exit: each starts 0,1 s after the
  /// previous one and takes 0,4 s (out is 1,1 s long).
  double _stagger(double out, int i) =>
      Curves.easeOut.transform(((out * 1.1 - i * .1) / .4).clamp(0.0, 1.0));

  List<Widget> _blocks(
    BuildContext context,
    Size size,
    double top,
    double appear,
  ) {
    final w = size.width - 48;
    final y0 = top + FigmaHeader.height;
    // Where the home's parts are (greeting, date, workout card, "Sua
    // semana", the days, "Seu dia", the day card), close enough that the
    // fade lands on the real component.
    final parts = <(double, double, double, double)>[
      (24 + 34 + 10, top + 22 + 12, 130, 24),
      (size.width - 24 - 48, top + 22, 48, 48),
      (24, y0 + 8, w * .78, 40),
      (24, y0 + 56, w * .55, 40),
      (24, y0 + 110, w * .5, 18),
      (24, y0 + 142, w, w * .52),
      (24, y0 + 158 + w * .52, w * .42, 24),
      (24, y0 + 196 + w * .52, w, 58),
      (24, y0 + 274 + w * .52, w * .3, 24),
      (24, y0 + 312 + w * .52, w, 96),
    ];
    return [
      for (final (i, (x, y, bw, bh)) in parts.indexed)
        Positioned(
          left: x,
          top: y,
          width: bw,
          height: bh,
          child: Opacity(
            opacity: (appear * (1 - _stagger(out, i + 1))).clamp(0.0, 1.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xffe3e9e1),
                borderRadius: BorderRadius.circular(i == 1 ? 24 : 14),
              ),
            ),
          ),
        ),
    ];
  }
}
