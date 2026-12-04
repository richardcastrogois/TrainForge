import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:trainforge/core/l10n/localized_context.dart';
import 'package:trainforge/core/motion/app_motion.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/catalog/presentation/catalog_page.dart';
import 'package:trainforge/features/food_reference/presentation/food_page.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';
import '../auth_controller.dart';
import '../widgets/google_sign_in_button.dart';

/// "Conheça o app sem criar conta": short stories about what the app has
/// and what is different about it, each with a small moving picture. They
/// advance by themselves (hold to pause), a tap on the right goes on and on
/// the left goes back. The last one opens the public areas or the sign-in.
/// With reduced motion nothing moves and nothing advances by itself.
class GuestPage extends StatefulWidget {
  final AuthController controller;
  const GuestPage({super.key, required this.controller});

  @override
  State<GuestPage> createState() => _GuestPageState();
}

class _Story {
  final String key;
  final Color Function(BuildContext) color;
  const _Story(this.key, this.color);
}

class _GuestPageState extends State<GuestPage> with TickerProviderStateMixin {
  static final stories = [
    _Story('today', (c) => c.tf.soft),
    _Story('food', (c) => c.tf.nutrition),
    _Story('training', (c) => c.tf.blue),
    _Story('you', (c) => c.tf.pink),
    _Story('trust', (c) => c.tf.accent),
  ];

  int index = 0;
  late final AnimationController progress =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _go(index + 1);
        });

  /// Drives the picture of the open story: 0 on entering, 1 when drawn.
  late final AnimationController picture = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  bool get still => AppMotion.reduced(context);
  bool get last => index == stories.length - 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _start();
  }

  void _start() {
    if (still) {
      picture.value = 1;
      progress.value = 0;
      return;
    }
    picture.forward(from: 0);
    if (!last) progress.forward(from: 0);
  }

  void _go(int to) {
    if (to < 0 || to >= stories.length) return;
    progress.stop();
    setState(() => index = to);
    _start();
  }

  @override
  void dispose() {
    progress.dispose();
    picture.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final story = stories[index];
    final duration = still ? Duration.zero : const Duration(milliseconds: 420);
    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      color: story.color(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onLongPressStart: (_) => progress.stop(),
            onLongPressEnd: (_) {
              if (!still && !last) progress.forward();
            },
            onTapUp: (d) {
              final w = MediaQuery.sizeOf(context).width;
              _go(d.localPosition.dx < w / 3 ? index - 1 : index + 1);
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Bars(
                    count: stories.length,
                    index: index,
                    progress: progress,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                        tooltip: context.l10n.back,
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(Icons.close),
                      ),
                      const Spacer(),
                      if (!last)
                        TextButton(
                          onPressed: () => _go(stories.length - 1),
                          child: Text(l('tourSkip')),
                        ),
                    ],
                  ),
                  // Scrolls only when the phone is small or the text large.
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AnimatedSwitcher(
                            duration: duration,
                            switchInCurve: Curves.easeOutCubic,
                            transitionBuilder: (child, a) => FadeTransition(
                              opacity: a,
                              child: SlideTransition(
                                position: Tween(
                                  begin: const Offset(.06, 0),
                                  end: Offset.zero,
                                ).animate(a),
                                child: child,
                              ),
                            ),
                            child: _StoryBody(
                              key: ValueKey(story.key),
                              story: story.key,
                              t: picture,
                            ),
                          ),
                          if (last) ..._actions(context),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _actions(BuildContext context) {
    return [
      OutlinedButton(
        onPressed: () => Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => CatalogPage()),
        ),
        child: Text(context.l10n.publicCatalog),
      ),
      const SizedBox(height: 10),
      OutlinedButton(
        onPressed: () => Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => FoodPage()),
        ),
        child: Text(context.l10n.publicFood),
      ),
      const SizedBox(height: 12),
      GoogleSignInButton(
        label: context.l10n.signInGoogle,
        // Return to the entry first so the signed-in shell is not left below this route.
        onPressed: () {
          Navigator.pop(context);
          widget.controller.login();
        },
      ),
    ];
  }
}

class _Bars extends StatelessWidget {
  final int count, index;
  final Animation<double> progress;
  const _Bars({
    required this.count,
    required this.index,
    required this.progress,
  });
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AnimatedBuilder(
      animation: progress,
      builder: (context, _) => Row(
        spacing: 6,
        children: [
          for (var i = 0; i < count; i++)
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  minHeight: 4,
                  value: i < index
                      ? 1
                      : i > index
                      ? 0
                      : (index == count - 1 ? 1 : progress.value),
                  color: context.tf.primary,
                  backgroundColor: context.tf.ink.withValues(alpha: .14),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Title, text and the moving picture of one story.
class _StoryBody extends StatelessWidget {
  final String story;
  final Animation<double> t;
  const _StoryBody({super.key, required this.story, required this.t});

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: context.tf.primary,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            l('guest_${story}_tag'),
            style: TextStyle(
              color: context.tf.onPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          header: true,
          child: Text(
            l('guest_${story}_title'),
            style: const TextStyle(
              fontSize: 30,
              height: 1.1,
              fontWeight: FontWeight.w800,
              letterSpacing: -.4,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          l('guest_${story}_body'),
          style: TextStyle(
            fontSize: 15,
            height: 1.45,
            color: context.tf.cardMuted,
          ),
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.tf.surface.withValues(alpha: .6),
            borderRadius: BorderRadius.circular(28),
          ),
          child: ExcludeSemantics(
            child: AnimatedBuilder(
              animation: t,
              builder: (context, _) => switch (story) {
                'today' => _Today(t.value),
                'food' => _Food(t.value),
                'training' => _Training(t.value),
                'you' => _You(t.value),
                _ => _Trust(t.value),
              },
            ),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }
}

/// [t] staggered for the [i]-th of several items, eased.
double _stagger(double t, int i, {double step = .15}) => Curves.easeOutCubic
    .transform(((t - i * step) / (1 - step * 2)).clamp(0, 1));

Widget _slideIn(double v, Widget child) => Opacity(
  opacity: v,
  child: Transform.translate(offset: Offset(0, 18 * (1 - v)), child: child),
);

class _Row extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final String? detail;
  const _Row(this.icon, this.color, this.text, [this.detail]);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: context.tf.surface,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: context.tf.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (detail != null)
                Text(
                  detail!,
                  style: TextStyle(fontSize: 12, color: context.tf.muted),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Today extends StatelessWidget {
  final double t;
  const _Today(this.t);
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final ring = Curves.easeOutCubic.transform(t) * .65;
    return Column(
      spacing: 10,
      children: [
        SizedBox(
          height: 170,
          child: AspectRatio(
            aspectRatio: 1,
            child: CustomPaint(
              painter: _Ring(
                value: ring,
                track: context.tf.soft,
                colors: [
                  context.tf.primary,
                  context.tf.accent,
                  context.tf.blue,
                ],
              ),
              child: Center(
                child: Text(
                  '${(ring * 100).round()}%',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
        _slideIn(
          _stagger(t, 1),
          _Row(Icons.restaurant, context.tf.nutrition, l('guest_today_r1')),
        ),
        _slideIn(
          _stagger(t, 2),
          _Row(Icons.water_drop_outlined, context.tf.blue, l('guest_today_r2')),
        ),
        _slideIn(
          _stagger(t, 3),
          _Row(Icons.fitness_center, context.tf.soft, l('guest_today_r3')),
        ),
      ],
    );
  }
}

class _Ring extends CustomPainter {
  final double value;
  final Color track;
  final List<Color> colors;
  _Ring({required this.value, required this.track, required this.colors});
  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: s - 22,
      height: s - 22,
    );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, stroke..color = track);
    // Three slices that fill one after the other.
    var start = -math.pi / 2;
    final each = value / colors.length;
    for (final c in colors) {
      final sweep = math.pi * 2 * each;
      if (sweep > 0) {
        canvas.drawArc(rect, start, sweep, false, stroke..color = c);
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_Ring old) => old.value != value;
}

class _Food extends StatelessWidget {
  final double t;
  const _Food(this.t);
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    // TACO values per portion (rice 100 g, beans 80 g, kale 50 g).
    const kcal = [128, 61, 45];
    final names = ['guest_food_r1', 'guest_food_r2', 'guest_food_r3'];
    final total = [
      for (final (i, k) in kcal.indexed) k * _stagger(t, i),
    ].fold<double>(0, (a, b) => a + b);
    return Column(
      spacing: 10,
      children: [
        for (final (i, name) in names.indexed)
          _slideIn(
            _stagger(t, i),
            _Row(
              Icons.rice_bowl_outlined,
              [context.tf.yellow, context.tf.nutrition, context.tf.soft][i],
              l(name),
              '${kcal[i]} kcal · TACO',
            ),
          ),
        const SizedBox(height: 12),
        Text(
          '${total.round()} kcal',
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            color: context.tf.primary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(l('guest_food_total'), style: TextStyle(color: context.tf.muted)),
      ],
    );
  }
}

class _Training extends StatelessWidget {
  final double t;
  const _Training(this.t);
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    return Column(
      spacing: 10,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _slideIn(
          _stagger(t, 0),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: TrainForgeTheme.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  l('guest_training_place'),
                  style: const TextStyle(
                    color: TrainForgeTheme.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l('guest_training_card'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Row(
                  spacing: 6,
                  children: [
                    const Icon(
                      Icons.verified_outlined,
                      size: 16,
                      color: TrainForgeTheme.accent,
                    ),
                    Expanded(
                      child: Text(
                        l('guest_training_source'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        _slideIn(
          _stagger(t, 1),
          _Row(Icons.home_outlined, context.tf.soft, l('guest_training_r1')),
        ),
        _slideIn(
          _stagger(t, 2),
          _Row(Icons.park_outlined, context.tf.soft, l('guest_training_r2')),
        ),
        _slideIn(
          _stagger(t, 3),
          _Row(Icons.fitness_center, context.tf.soft, l('guest_training_r3')),
        ),
      ],
    );
  }
}

class _You extends StatelessWidget {
  final double t;
  const _You(this.t);
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final chips = l('guest_you_chips').split('|');
    return Align(
      alignment: Alignment.topLeft,
      child: Wrap(
        spacing: 8,
        runSpacing: 10,
        children: [
          for (final (i, c) in chips.indexed)
            Transform.scale(
              scale: .6 + .4 * _stagger(t, i, step: .08),
              child: Opacity(
                opacity: _stagger(t, i, step: .08),
                child: Chip(
                  label: Text(
                    c,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  backgroundColor: context.tf.surface,
                  side: BorderSide.none,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Trust extends StatelessWidget {
  final double t;
  const _Trust(this.t);
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final rows = [
      (Icons.wifi_off_outlined, 'guest_trust_r1'),
      (Icons.menu_book_outlined, 'guest_trust_r2'),
      (Icons.lock_outline, 'guest_trust_r3'),
      (Icons.translate, 'guest_trust_r4'),
    ];
    return Column(
      spacing: 10,
      children: [
        for (final (i, (icon, k)) in rows.indexed)
          _slideIn(
            _stagger(t, i, step: .12),
            _Row(icon, context.tf.soft, l(k)),
          ),
      ],
    );
  }
}
