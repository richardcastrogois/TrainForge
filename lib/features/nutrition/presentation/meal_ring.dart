import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';

/// One colour per meal, the same on the food card and on Energia do dia.
const mealColors = {
  'breakfast': Color(0xfff2cf55),
  'morningSnack': Color(0xffb9d86a),
  'lunch': Color(0xff8cc36a),
  'afternoonSnack': Color(0xfff3a877),
  'dinner': Color(0xff6fb9dd),
  'supper': Color(0xff9a8fd8),
};

const mealEmojis = {
  'breakfast': '☕',
  'morningSnack': '🍌',
  'lunch': '🍛',
  'afternoonSnack': '🍎',
  'dinner': '🍲',
  'supper': '🌙',
};

/// A ring cut in one slice per meal. [shares] sets each slice's size (in
/// order); a slice not [filled] stays grey. Grows once when it appears,
/// still with reduced motion. [child] sits in the middle.
class MealSplitRing extends StatelessWidget {
  final List<(String kind, double share, bool filled)> slices;
  final double size;
  final Widget child;
  const MealSplitRing({
    super.key,
    required this.slices,
    required this.size,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final stroke = size * .11;
    return SizedBox.square(
      dimension: size,
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: still ? 1 : 0, end: 1),
          duration: still ? Duration.zero : const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, grown, child) => CustomPaint(
            painter: _SlicePainter(
              slices: slices,
              grown: grown,
              stroke: stroke,
              track: context.tf.soft,
            ),
            child: child,
          ),
          child: Padding(
            padding: EdgeInsets.all(stroke + 8),
            child: Center(child: FittedBox(child: child)),
          ),
        ),
      ),
    );
  }
}

class _SlicePainter extends CustomPainter {
  final List<(String, double, bool)> slices;
  final double grown, stroke;
  final Color track;
  const _SlicePainter({
    required this.slices,
    required this.grown,
    required this.stroke,
    required this.track,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - stroke / 2 - 2;
    final rect = Rect.fromCircle(center: c, radius: r);
    final total = slices.fold<double>(0, (a, s) => a + s.$2);
    if (total <= 0) return;
    // A small gap between slices, in radians.
    final gap = slices.length > 1 ? .07 : 0.0;
    var start = -math.pi / 2;
    for (final (kind, share, filled) in slices) {
      final sweep = math.pi * 2 * share / total;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt
        ..color = filled ? (mealColors[kind] ?? track) : track;
      final draw = math.max(0.0, (sweep - gap) * grown);
      canvas.drawArc(rect, start + gap / 2, draw, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_SlicePainter old) =>
      old.grown != grown || old.slices != slices || old.track != track;
}
