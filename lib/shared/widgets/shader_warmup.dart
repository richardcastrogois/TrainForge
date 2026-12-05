import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:trainforge/shared/widgets/glass_surface.dart';

/// Paints, almost invisibly in a corner, the effects the main screens use
/// (background blur of the glass bar and header, rounded clips, gradients,
/// shadows), so the graphics engine prepares them while the person is
/// still on the first questions. Without it, the first frame of the main
/// screen right after installing took seconds (measured on a Galaxy A34:
/// one 2,8 s frame) and the person saw a blank screen.
class ShaderWarmup extends StatelessWidget {
  final Widget child;
  const ShaderWarmup({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      child,
      Positioned(
        left: 0,
        bottom: 0,
        width: 24,
        height: 24,
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: Opacity(
              opacity: .01,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xffd8eb90), Color(0xff215e52)],
                      ),
                      shape: RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      shadows: const [
                        BoxShadow(color: Color(0x33183e32), blurRadius: 16),
                      ],
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      // The premium liquid glass (bar, header, buttons) has its own shader:
      // after installing or updating, preparing it held the first frame of
      // the main screen for about 2,4 s (Galaxy A34). Drawing it here does
      // that while the session is still being confirmed.
      const Positioned(
        left: 24,
        bottom: 0,
        width: 24,
        height: 24,
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: Opacity(
              opacity: .01,
              child: GlassSurface(
                borderRadius: BorderRadius.all(Radius.circular(8)),
                tint: Color(0x33ffffff),
                child: SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
