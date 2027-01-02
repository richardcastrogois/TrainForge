import 'package:flutter/material.dart';

@immutable
class TrainForgeColors extends ThemeExtension<TrainForgeColors> {
  final Map<String, Color> values;
  const TrainForgeColors(this.values);
  static const light = TrainForgeColors({
    'background': Color(0xfff6f6f1),
    'surface': Colors.white,
    'ink': Color(0xff142f2c),
    'muted': Color(0xff586662),
    'cardMuted': Color(0xff506258),
    'primary': Color(0xff215e52),
    'onPrimary': Colors.white,
    'accent': Color(0xffd8eb90),
    'nutrition': Color(0xfff5e3d5),
    'soft': Color(0xffe8eee3),
    'blue': Color(0xffc9eaf7),
    'yellow': Color(0xfff8eba5),
    'pink': Color(0xfff8d6e8),
    'outline': Color(0xff9aaba2),
    'navSurface': Color(0xffe8f0e8),
    'navBorder': Color(0xffc5d9cf),
    'warningInk': Color(0xff96420a),
    'water': Color(0xff2f7fcf),
    'waterSoft': Color(0xffdcebf9),
    'waterFill': Color(0xffb9d7f3),
    'waterInk': Color(0xff1c4f83),
    'dangerSoft': Color(0xfff6d9d0),
    'dangerInk': Color(0xff9a3b1d),
  });
  // Author-selected "Preto e menta" (Jan 2027): near-black canvas, mint for
  // actions, and the coloured cards of the light theme in deep tones.
  static const dark = TrainForgeColors({
    'background': Color(0xff070a09),
    'surface': Color(0xff161c1a),
    'ink': Color(0xfff2f6f3),
    'muted': Color(0xffb2bfb9),
    'cardMuted': Color(0xffb2bfb9),
    'primary': Color(0xff8ad0b4),
    'onPrimary': Color(0xff06261d),
    'accent': Color(0xff1f4a3e),
    'nutrition': Color(0xff3f2b1d),
    'soft': Color(0xff202a27),
    'blue': Color(0xff133a52),
    'yellow': Color(0xff413911),
    'pink': Color(0xff46253a),
    'outline': Color(0xff768680),
    'navSurface': Color(0xff171e1b),
    'navBorder': Color(0xff3a4a44),
    'warningInk': Color(0xffffb27a),
    'water': Color(0xff7ab8ee),
    'waterSoft': Color(0xff133a52),
    'waterFill': Color(0xff2c6a96),
    'waterInk': Color(0xffd3e9fb),
    'dangerSoft': Color(0xff4a2319),
    'dangerInk': Color(0xffffb9a3),
  });
  Color get background => values['background']!;
  Color get surface => values['surface']!;
  Color get ink => values['ink']!;
  Color get muted => values['muted']!;
  Color get cardMuted => values['cardMuted']!;
  Color get primary => values['primary']!;
  Color get onPrimary => values['onPrimary']!;
  Color get accent => values['accent']!;
  Color get nutrition => values['nutrition']!;
  Color get soft => values['soft']!;
  Color get blue => values['blue']!;
  Color get yellow => values['yellow']!;
  Color get pink => values['pink']!;
  Color get outline => values['outline']!;
  Color get navSurface => values['navSurface']!;
  Color get navBorder => values['navBorder']!;

  /// Orange for words and small icons: the brand orange is too light to read.
  Color get warningInk => values['warningInk']!;

  /// Water: the line and icon, the card, the filled part and its words.
  Color get water => values['water']!;
  Color get waterSoft => values['waterSoft']!;
  Color get waterFill => values['waterFill']!;
  Color get waterInk => values['waterInk']!;

  /// Delete actions.
  Color get dangerSoft => values['dangerSoft']!;
  Color get dangerInk => values['dangerInk']!;
  @override
  TrainForgeColors copyWith({Map<String, Color>? colors}) =>
      TrainForgeColors({...values, ...?colors});
  @override
  TrainForgeColors lerp(covariant TrainForgeColors? other, double t) =>
      other == null
      ? this
      : TrainForgeColors({
          for (final key in values.keys)
            key: Color.lerp(values[key], other.values[key], t)!,
        });
}

extension TrainForgeContext on BuildContext {
  TrainForgeColors get tf =>
      Theme.of(this).extension<TrainForgeColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? TrainForgeColors.dark
          : TrainForgeColors.light);

  /// A pastel of the light theme as a card colour: in the dark theme the same
  /// hue, deep, so the light words on it stay readable.
  Color tfTint(Color light) => Theme.of(this).brightness == Brightness.dark
      ? HSLColor.fromColor(
          light,
        ).withSaturation(.4).withLightness(.18).toColor()
      : light;
}
