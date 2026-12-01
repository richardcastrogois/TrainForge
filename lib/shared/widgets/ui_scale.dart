import 'package:flutter/widgets.dart';

/// How much the tabs grow with the phone. The layouts are drawn for a
/// small common phone (360×780 with status and navigation bars, a body of
/// 360×708) where they fill the screen exactly; a bigger phone scales
/// everything (cards, rings, icons, text and the bottom bar) by the same
/// factor, so the page fills the same share of any screen without
/// scrolling and without empty space at the bottom. Very small phones
/// shrink a little and may scroll.
class UiScale extends InheritedWidget {
  final double factor;
  const UiScale({super.key, required this.factor, required super.child});

  /// The body the layouts were drawn for (logical pixels).
  static const reference = Size(360, 708);
  static const min = .9, max = 1.3;

  /// The factor for a body of [size]: the smaller of the height and width
  /// ratios, so nothing gets wider than the phone.
  static double forBody(Size size) {
    final f = [
      size.height / reference.height,
      size.width / reference.width,
    ].reduce((a, b) => a < b ? a : b);
    return f.clamp(min, max);
  }

  static UiScale? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<UiScale>();

  static double of(BuildContext context) => maybeOf(context)?.factor ?? 1;

  @override
  bool updateShouldNotify(UiScale old) => old.factor != factor;
}

extension UiScaleContext on BuildContext {
  /// [v] logical pixels at the reference phone, scaled to this one.
  double ui(double v) => v * UiScale.of(this);

  /// Inside the scaled tabs the compact layout is the base; elsewhere it is
  /// used on short screens only.
  bool get uiCompact =>
      UiScale.maybeOf(this) != null || MediaQuery.sizeOf(this).height < 860;
}

/// Measures the body it is given and scales what is inside: [UiScale] for
/// sizes and the text scale for text (on top of the person's own setting).
class UiScaleArea extends StatelessWidget {
  final Widget child;
  const UiScaleArea({super.key, required this.child});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final f = UiScale.forBody(Size(box.maxWidth, box.maxHeight));
      final own = MediaQuery.textScalerOf(context);
      return MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(own.scale(14) / 14 * f)),
        child: UiScale(factor: f, child: child),
      );
    },
  );
}
