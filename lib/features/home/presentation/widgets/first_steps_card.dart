import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';

/// First use: three steps to make the app yours, with a green ring of
/// progress; the next step to do carries the only button.
class FirstStepsCard extends StatelessWidget {
  final bool answered;
  final VoidCallback answer, recordMeal;
  const FirstStepsCard({
    super.key,
    required this.answered,
    required this.answer,
    required this.recordMeal,
  });

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final steps = [
      ('stepAccount', true, null),
      ('stepAnswers', answered, answer),
      ('stepMeal', false, recordMeal),
    ];
    final done = steps.where((s) => s.$2).length;
    final next = steps.indexWhere((s) => !s.$2);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: context.tf.surface,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(22),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SizedBox.square(
                  dimension: 48,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: done / steps.length),
                    duration: still
                        ? Duration.zero
                        : const Duration(milliseconds: 1200),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => CustomPaint(
                      painter: _Ring(v, context.tf.soft, context.tf.primary),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l('stepsDone')
                            .replaceAll('{n}', '$done')
                            .replaceAll('{t}', '${steps.length}'),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        l('stepsHint'),
                        style: TextStyle(fontSize: 12, color: context.tf.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final (i, (key, ok, action)) in steps.indexed)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: context.tf.soft)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: ok ? context.tf.primary : null,
                        border: Border.all(
                          color: ok ? context.tf.primary : context.tf.soft,
                          width: 2,
                        ),
                      ),
                      child: ok
                          ? Icon(
                              Icons.check,
                              size: 16,
                              color: context.tf.onPrimary,
                            )
                          : Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: context.tf.primary,
                              ),
                            ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l(key),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: ok ? context.tf.muted : context.tf.ink,
                          decoration: ok ? TextDecoration.lineThrough : null,
                        ),
                      ),
                    ),
                    if (!ok && action != null)
                      // Large text shrinks the button instead of overflowing.
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: i == next
                              ? FilledButton(
                                  onPressed: action,
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(48, 40),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                  ),
                                  child: Text(l('stepStart')),
                                )
                              : TextButton(
                                  onPressed: action,
                                  child: Text(l('stepGo')),
                                ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  final double value;
  final Color track, color;
  const _Ring(this.value, this.track, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2 - 4;
    final c = size.center(Offset.zero);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, r, p..color = track);
    if (value <= 0) return;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * value,
      false,
      p..color = color,
    );
  }

  @override
  bool shouldRepaint(_Ring old) => old.value != value;
}
