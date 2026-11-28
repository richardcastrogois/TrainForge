import 'package:flutter/material.dart';

/// The weigh-in icon: a body with "kg" beside it, drawn straight on the
/// round buttons (no box), since the "+" buttons carry no name.
class WeighIcon extends StatelessWidget {
  final double size;
  final Color? color;
  const WeighIcon({super.key, this.size = 24, this.color});
  @override
  Widget build(BuildContext context) => Semantics(
    excludeSemantics: true,
    child: CustomPaint(
      size: Size.square(size),
      painter: _BodyKgPainter(color ?? IconTheme.of(context).color!),
    ),
  );
}

class _BodyKgPainter extends CustomPainter {
  final Color color;
  const _BodyKgPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 24;
    final fill = Paint()..color = color;
    // Head.
    canvas.drawCircle(Offset(7.6 * u, 4.4 * u), 2.5 * u, fill);
    // Torso with arms, then the legs.
    final body = Path()
      ..moveTo(3.4 * u, 10 * u)
      ..cubicTo(3.4 * u, 8.6 * u, 4.4 * u, 7.6 * u, 5.8 * u, 7.6 * u)
      ..lineTo(9.4 * u, 7.6 * u)
      ..cubicTo(10.8 * u, 7.6 * u, 11.8 * u, 8.6 * u, 11.8 * u, 10 * u)
      ..lineTo(11.8 * u, 15 * u)
      ..lineTo(10.2 * u, 15 * u)
      ..lineTo(10.2 * u, 21.4 * u)
      ..lineTo(5 * u, 21.4 * u)
      ..lineTo(5 * u, 15 * u)
      ..lineTo(3.4 * u, 15 * u)
      ..close();
    canvas.drawPath(body, fill);
    final kg = TextPainter(
      text: TextSpan(
        text: 'kg',
        style: TextStyle(
          fontSize: 8.6 * u,
          fontWeight: FontWeight.w800,
          color: color,
          height: 1,
          letterSpacing: -.2 * u,
          fontFamily: 'Inter',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    // Beside the body, sitting at hip height.
    kg.paint(canvas, Offset(13 * u, 15.2 * u - kg.height));
  }

  @override
  bool shouldRepaint(_BodyKgPainter old) => old.color != color;
}
