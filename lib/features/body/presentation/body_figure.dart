import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/body/domain/measures.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';
import 'package:trainforge/shared/widgets/info_note.dart';

/// Monk Skin Tone scale, lightest to darkest (CC BY 4.0, Google).
const monkTones = [
  Color(0xfff6ede4),
  Color(0xfff3e7db),
  Color(0xfff7ead0),
  Color(0xffeadaba),
  Color(0xffd7bd96),
  Color(0xffa07e56),
  Color(0xff825c43),
  Color(0xff604134),
  Color(0xff3a312a),
  Color(0xff292420),
];

/// Who appears in the body examples. Body, hair, age and tone are
/// independent: no option depends on another, none means a gender,
/// ethnicity or religion. Only the drawings change, never a calculation.
class FigureLook {
  final String body, hair, age, leg;
  final int tone;
  const FigureLook({
    this.body = 'flat',
    this.hair = 'curto',
    this.age = 'adulta',
    this.leg = 'duas',
    this.tone = 5,
  });

  /// The saved choice; without one, the body follows the table chosen for
  /// the measures (only as a starting point) and the rest the defaults.
  factory FigureLook.of(BuildContext context, {String? reference}) {
    final p = OnboardingScope.maybeOf(context)?.profile;
    return FigureLook(
      body:
          p?.figureBody ??
          ((reference ?? p?.bodyReference) == 'female' ? 'bust' : 'flat'),
      hair: p?.figureHair ?? 'curto',
      age: p?.figureAge ?? 'adulta',
      leg: p?.figureLeg ?? 'duas',
      tone: p?.figureTone ?? 5,
    );
  }

  static const _young = {
    'curto': 'short2',
    'medio': 'medium1',
    'longo': 'long',
    'cacheado': 'longcurly',
    'sem': 'nohair',
  };
  // Grey hair has two drawings: long becomes a bun, the rest short.
  static const _old = {
    'curto': 'grayshort',
    'medio': 'grayshort',
    'longo': 'graybun',
    'cacheado': 'grayshort',
    'sem': 'nohair',
  };

  /// A below-knee prosthesis on one leg, in its own drawing of each body.
  String get bodyLayer =>
      '${body == 'bust' ? 'pose2' : 'pose'}${leg == 'protese' ? '-prost' : ''}';

  /// Tape lines of this body. With the prosthesis the calf is measured on
  /// the other leg.
  Map<MeasureSite, (double, double, double)> get lines => {
    ...figureLines[body]!,
    if (leg == 'protese' && body == 'bust') MeasureSite.calf: (.66, .82, .77),
  };
  String get headLayer => (age == 'idosa' ? _old : _young)[hair] ?? 'short2';
  String get faceLayer =>
      const {'jovem': 'cute', 'adulta': 'smile', 'idosa': 'calm'}[age] ??
      'smile';

  /// Every file of the drawing, for precaching.
  static Iterable<String> get allAssets => [
    for (final n in [
      'pose',
      'pose2',
      'pose-prost',
      'pose2-prost',
      ..._young.values,
      'grayshort',
      'graybun',
    ]) ...['$n.svg', '$n-skin.svg'],
    for (final f in ['cute', 'smile', 'calm']) 'face-$f.svg',
  ].map((f) => 'assets/body_figure/$f');
}

/// Tape lines on the figure, in fractions of its 1500×3291 frame:
/// x1, x2, y. Measured on the two bodies.
const figureLines = {
  'flat': {
    MeasureSite.neck: (.49, .58, .197),
    MeasureSite.chest: (.30, .75, .27),
    MeasureSite.arm: (.28, .39, .31),
    MeasureSite.armFlexed: (.28, .39, .29),
    MeasureSite.waist: (.39, .75, .415),
    MeasureSite.abdomen: (.40, .77, .46),
    MeasureSite.hip: (.39, .78, .51),
    MeasureSite.thigh: (.55, .75, .58),
    MeasureSite.calf: (.54, .68, .75),
  },
  'bust': {
    MeasureSite.neck: (.51, .60, .207),
    MeasureSite.chest: (.28, .76, .28),
    MeasureSite.arm: (.23, .32, .33),
    MeasureSite.armFlexed: (.23, .32, .30),
    MeasureSite.waist: (.32, .71, .425),
    MeasureSite.abdomen: (.31, .73, .467),
    MeasureSite.hip: (.32, .74, .52),
    MeasureSite.thigh: (.32, .53, .60),
    MeasureSite.calf: (.32, .46, .77),
  },
};

/// The frame's width ÷ height.
const figureAspect = 1500 / 3291;

/// The Open Peeps figure (Pablo Stanley, CC0) in layers: the skin layers
/// are tinted with the tone, the line art stays on top. [sway] rocks it
/// gently; it stays still when motion is reduced.
class BodyFigure extends StatefulWidget {
  final FigureLook look;
  final bool sway;
  const BodyFigure({super.key, required this.look, this.sway = false});

  @override
  State<BodyFigure> createState() => _BodyFigureState();
}

class _BodyFigureState extends State<BodyFigure>
    with SingleTickerProviderStateMixin {
  late final AnimationController motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );

  /// Every layer is loaded once, so switching hair or body never shows
  /// an empty frame while the new file is read.
  static bool _cached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_cached) {
      _cached = true;
      for (final asset in FigureLook.allAssets) {
        final loader = SvgAssetLoader(asset);
        svg.cache.putIfAbsent(
          loader.cacheKey(context),
          () => loader.loadBytes(context),
        );
      }
    }
    _update();
  }

  @override
  void didUpdateWidget(BodyFigure old) {
    super.didUpdateWidget(old);
    _update();
  }

  void _update() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.sway && !still) {
      if (!motion.isAnimating) motion.repeat(reverse: true);
    } else {
      motion
        ..stop()
        ..value = .5;
    }
  }

  @override
  void dispose() {
    motion.dispose();
    super.dispose();
  }

  Widget _layer(String name, {Color? tint}) => Positioned.fill(
    child: SvgPicture.asset(
      'assets/body_figure/$name.svg',
      fit: BoxFit.fill,
      excludeFromSemantics: true,
      colorFilter: tint == null
          ? null
          : ColorFilter.mode(tint, BlendMode.srcIn),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    final tone = monkTones[look.tone.clamp(0, 9)];
    final figure = AspectRatio(
      aspectRatio: figureAspect,
      child: Stack(
        children: [
          _layer('${look.bodyLayer}-skin', tint: tone),
          _layer(look.bodyLayer),
          _layer('${look.headLayer}-skin', tint: tone),
          _layer(look.headLayer),
          _layer('face-${look.faceLayer}'),
        ],
      ),
    );
    if (!widget.sway) return figure;
    return AnimatedBuilder(
      animation: motion,
      child: figure,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(motion.value) * 2 - 1;
        return Transform.translate(
          offset: Offset(0, -2.5 * (1 - t.abs())),
          child: Transform.rotate(
            angle: t * 0.024,
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        );
      },
    );
  }
}

/// "Quem aparece nos exemplos": body, tone, hair and age, each on its
/// own, saved at once. The preview sways and shows the waist line.
class FigurePicker extends StatelessWidget {
  const FigurePicker({super.key});

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final scope = OnboardingScope.maybeOf(context);
    final look = FigureLook.of(context);
    void save({
      String? body,
      String? hair,
      String? age,
      String? leg,
      int? tone,
    }) => scope?.saveFigure(
      body: body ?? look.body,
      hair: hair ?? look.hair,
      age: age ?? look.age,
      leg: leg ?? look.leg,
      tone: tone ?? look.tone,
    );
    final (_, _, waistY) = look.lines[MeasureSite.waist]!;
    Widget title(String k) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(
        l(k).toUpperCase(),
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          letterSpacing: .3,
          color: context.tf.primary,
        ),
      ),
    );
    Widget options(
      List<String> ids,
      String Function(String) label,
      String current,
      void Function(String) pick,
    ) => Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final id in ids)
          ChoiceChip(
            label: Text(label(id)),
            selected: id == current,
            showCheckmark: false,
            onSelected: (_) => pick(id),
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l('figureTitle'),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(
          l('figureHint'),
          style: TextStyle(fontSize: 13, color: context.tf.muted),
        ),
        const SizedBox(height: 12),
        Semantics(
          label: l('figurePreview'),
          image: true,
          child: Container(
            height: 300,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            clipBehavior: Clip.antiAlias,
            child: LayoutBuilder(
              builder: (context, box) {
                // The frame is taller than the drawing: crop its margins.
                const h = 330.0;
                final w = h * figureAspect;
                final top = -h * .06;
                return Stack(
                  children: [
                    Positioned(
                      left: (box.maxWidth - w) / 2,
                      top: top,
                      width: w,
                      height: h,
                      child: BodyFigure(look: look, sway: true),
                    ),
                    Positioned(
                      left: box.maxWidth * .14,
                      right: box.maxWidth * .14,
                      top: top + waistY * h,
                      child: const _DashedLine(),
                    ),
                    Positioned(
                      right: 10,
                      top: top + waistY * h - 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: TrainForgeTheme.highlight,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          l('siteShort_waist'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xff142f2c),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        title('figureBody'),
        options(
          OnboardingProfile.figureBodies,
          (id) => l('figureBody_$id'),
          look.body,
          (id) => save(body: id),
        ),
        title('figureTone'),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 0; i < monkTones.length; i++)
              Semantics(
                button: true,
                selected: i == look.tone,
                label: l('figureToneN').replaceAll('{n}', '${i + 1}'),
                excludeSemantics: true,
                onTap: () => save(tone: i),
                child: InkResponse(
                  onTap: () => save(tone: i),
                  radius: 24,
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: monkTones[i],
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: i == look.tone
                              ? context.tf.primary
                              : context.tf.outline,
                          width: i == look.tone ? 3 : 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        title('figureHair'),
        options(
          OnboardingProfile.figureHairs,
          (id) => l('figureHair_$id'),
          look.hair,
          (id) => save(hair: id),
        ),
        title('figureAge'),
        options(
          OnboardingProfile.figureAges,
          (id) => l('figureAge_$id'),
          look.age,
          (id) => save(age: id),
        ),
        title('figureLeg'),
        options(
          OnboardingProfile.figureLegs,
          (id) => l('figureLeg_$id'),
          look.leg,
          (id) => save(leg: id),
        ),
        const SizedBox(height: 14),
        InfoNote(kind: NoteKind.source, body: l('figureCredit')),
      ],
    );
  }
}

class _DashedLine extends StatelessWidget {
  const _DashedLine();
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 3,
    child: CustomPaint(painter: _Dashes(TrainForgeTheme.highlight)),
  );
}

class _Dashes extends CustomPainter {
  final Color color;
  const _Dashes(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var x = 0.0; x < size.width; x += 10) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset((x + 5).clamp(0, size.width), size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}
