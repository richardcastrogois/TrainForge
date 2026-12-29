import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/history/domain/month_history.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';

/// White rounded panel used by the month views.
class MonthPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const MonthPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: ShapeDecoration(
      color: context.tf.surface,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(24)),
    ),
    child: child,
  );
}

/// "‹ Novembro 2026 ›": goes back to earlier months; never past this one.
class MonthNav extends StatelessWidget {
  final Month month;
  final Month current;
  final ValueChanged<Month> onChange;
  const MonthNav({
    super.key,
    required this.month,
    required this.current,
    required this.onChange,
  });
  @override
  Widget build(BuildContext context) {
    final canNext = current.isAfter(month);
    final name = MaterialLocalizations.of(context).formatMonthYear(month.first);
    Widget arrow(IconData icon, String tip, VoidCallback? onTap) => IconButton(
      tooltip: tip,
      onPressed: onTap,
      style: IconButton.styleFrom(
        backgroundColor: context.tf.soft,
        foregroundColor: context.tf.primary,
        disabledBackgroundColor: context.tf.soft.withValues(alpha: .4),
      ),
      icon: Icon(icon),
    );
    return MonthPanel(
      padding: const EdgeInsets.all(6),
      child: Row(
        children: [
          arrow(
            Icons.chevron_left,
            shellLabel(context, 'monthPrevious'),
            () => onChange(month.previous),
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                name[0].toUpperCase() + name.substring(1),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
          ),
          arrow(
            Icons.chevron_right,
            shellLabel(context, 'monthNext'),
            canNext ? () => onChange(month.next) : null,
          ),
        ],
      ),
    );
  }
}

/// One number of the month and, under it, the difference to the month
/// before (or why there is none).
class CompareTile extends StatelessWidget {
  final String label, value;
  final String? unit, note;
  const CompareTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.note,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
    decoration: ShapeDecoration(
      color: context.tf.soft,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(16)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11.5, color: context.tf.muted)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                if (unit != null)
                  TextSpan(
                    text: ' $unit',
                    style: TextStyle(fontSize: 12, color: context.tf.muted),
                  ),
              ],
            ),
          ),
        ),
        if (note != null)
          Text(
            note!,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: context.tf.primary,
            ),
          ),
      ],
    ),
  );
}

/// Two tiles side by side; stacked with very large text.
class CompareRow extends StatelessWidget {
  final List<Widget> children;
  const CompareRow({super.key, required this.children});
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(10) > 16) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: children,
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [for (final c in children) Expanded(child: c)],
      ),
    );
  }
}

/// Picks the day under a tap on a chart that spreads [days] days between
/// [left] and the right edge minus [right].
int _dayAt(double x, double width, int days, double left, double right) {
  final usable = width - left - right;
  if (days <= 1 || usable <= 0) return 1;
  return ((x - left) / usable * (days - 1)).round().clamp(0, days - 1) + 1;
}

TextPainter _text(String s, Color color, {bool bold = false}) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontSize: 10,
      color: color,
      fontFamily: 'Inter',
      fontWeight: bold ? FontWeight.w700 : null,
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout();

const _labelDays = [1, 8, 15, 22];

/// Every day of the month on the x axis; a smooth line joins days in a row
/// with a value and stops on a day without one. A lone day is a dot.
class MonthLineChart extends StatelessWidget {
  final Map<int, double> values;
  final int days;
  final int? today, selected;
  final ValueChanged<int>? onDay;
  final String Function(double)? format;

  /// The month's average, drawn as a dashed line labelled [averageLabel].
  final double? average;
  final String? averageLabel;
  final double height;
  const MonthLineChart({
    super.key,
    required this.values,
    required this.days,
    this.today,
    this.selected,
    this.onDay,
    this.format,
    this.average,
    this.averageLabel,
    this.height = 170,
  });
  static const left = 30.0, right = 8.0;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final chart = LayoutBuilder(
      builder: (context, box) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: onDay == null
            ? null
            : (d) => onDay!(
                _dayAt(d.localPosition.dx, box.maxWidth, days, left, right),
              ),
        child: TweenAnimationBuilder<double>(
          // Restarts the drawing when the month changes.
          key: ValueKey(Object.hashAll([days, ...values.keys])),
          tween: Tween(begin: still ? 1 : 0, end: 1),
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) => CustomPaint(
            size: Size(box.maxWidth, height),
            painter: _LinePainter(
              average: average,
              averageLabel: averageLabel,
              values: values,
              days: days,
              today: today,
              selected: selected,
              progress: t,
              line: context.tf.primary,
              soft: context.tf.soft,
              muted: context.tf.muted,
              surface: context.tf.surface,
              format: format ?? (v) => v.toStringAsFixed(0),
            ),
          ),
        ),
      ),
    );
    // The drawn average is also read out.
    return averageLabel == null
        ? chart
        : Semantics(label: averageLabel, child: chart);
  }
}

class _LinePainter extends CustomPainter {
  final double? average;
  final String? averageLabel;
  final Map<int, double> values;
  final int days;
  final int? today, selected;
  final double progress;
  final Color line, soft, muted, surface;
  final String Function(double) format;
  _LinePainter({
    this.average,
    this.averageLabel,
    required this.values,
    required this.days,
    required this.today,
    required this.selected,
    required this.progress,
    required this.line,
    required this.soft,
    required this.muted,
    required this.surface,
    required this.format,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const top = 10.0, bottom = 22.0;
    const l = MonthLineChart.left, r = MonthLineChart.right;
    final plotH = size.height - top - bottom;
    double x(int d) =>
        l + (d - 1) * (size.width - l - r) / math.max(1, days - 1);
    final all = [...values.values, ?average];
    var lo = all.fold<double>(double.infinity, math.min);
    var hi = all.fold<double>(-double.infinity, math.max);
    if (values.isEmpty) {
      lo = 0;
      hi = 1;
    }
    // At least 1 unit of range, with a little air above and below.
    final mid = (lo + hi) / 2, half = math.max(.5, (hi - lo) / 2) * 1.25;
    lo = mid - half;
    hi = mid + half;
    double y(double v) => top + (hi - v) / (hi - lo) * plotH;

    final grid = Paint()
      ..color = soft
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final v = lo + (hi - lo) * (i + .5) / 3;
      final yy = y(v);
      canvas.drawLine(Offset(l, yy), Offset(size.width - r, yy), grid);
      final tp = _text(format(v), muted);
      tp.paint(canvas, Offset(0, yy - tp.height / 2));
    }
    for (final d in [..._labelDays, days]) {
      final tp = _text('$d', muted);
      tp.paint(
        canvas,
        Offset(
          (x(d) - tp.width / 2).clamp(0, size.width - tp.width),
          size.height - tp.height,
        ),
      );
    }
    if (average != null) {
      // Dashed line of the month's average, with its value on the left.
      final ay = y(average!);
      final dash = Paint()
        ..color = line.withValues(alpha: .7)
        ..strokeWidth = 1.4;
      for (var dx = l; dx < size.width - r; dx += 7) {
        canvas.drawLine(
          Offset(dx, ay),
          Offset(math.min(dx + 4, size.width - r), ay),
          dash,
        );
      }
      if (averageLabel != null) {
        final tp = _text(averageLabel!, line, bold: true);
        final at = Offset(l + 4, ay - tp.height - 3);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(at.dx - 4, at.dy - 1, tp.width + 8, tp.height + 2),
            const Radius.circular(6),
          ),
          Paint()..color = surface,
        );
        tp.paint(canvas, at);
      }
    }
    if (selected != null) {
      canvas.drawLine(
        Offset(x(selected!), top),
        Offset(x(selected!), top + plotH),
        Paint()
          ..color = line.withValues(alpha: .25)
          ..strokeWidth = 2,
      );
    }

    // Segments of days in a row, smoothed (Catmull-Rom as cubic Béziers).
    final clipRight = l + (size.width - l - r) * progress;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, clipRight + 6, size.height));
    final stroke = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    var run = <Offset>[];
    void flush() {
      if (run.length >= 2) {
        final p = Path()..moveTo(run.first.dx, run.first.dy);
        for (var i = 0; i < run.length - 1; i++) {
          final p0 = i == 0 ? run[i] : run[i - 1];
          final p1 = run[i], p2 = run[i + 1];
          final p3 = i + 2 < run.length ? run[i + 2] : p2;
          p.cubicTo(
            p1.dx + (p2.dx - p0.dx) / 6,
            p1.dy + (p2.dy - p0.dy) / 6,
            p2.dx - (p3.dx - p1.dx) / 6,
            p2.dy - (p3.dy - p1.dy) / 6,
            p2.dx,
            p2.dy,
          );
        }
        canvas.drawPath(p, stroke);
      }
      run = [];
    }

    for (var d = 1; d <= days; d++) {
      final v = values[d];
      if (v == null) {
        flush();
      } else {
        run.add(Offset(x(d), y(v)));
      }
    }
    flush();
    for (final e in values.entries) {
      final c = Offset(x(e.key), y(e.value));
      final alone = values[e.key - 1] == null && values[e.key + 1] == null;
      if (e.key == today) {
        canvas.drawCircle(c, 6, Paint()..color = surface);
        canvas.drawCircle(c, 4.5, Paint()..color = TrainForgeTheme.highlight);
      } else if (alone) {
        canvas.drawCircle(c, 3.6, Paint()..color = line);
      } else {
        canvas.drawCircle(c, 3.4, Paint()..color = surface);
        canvas.drawCircle(
          c,
          3.4,
          Paint()
            ..color = line
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.progress != progress ||
      old.values != values ||
      old.selected != selected ||
      old.average != average ||
      old.averageLabel != averageLabel ||
      old.line != line;
}

/// One bar per day; days without a record have no bar. An optional goal
/// line, and bars that reach it in the strong color.
class MonthBarChart extends StatelessWidget {
  final Map<int, num> values;
  final int days;
  final num? goal;
  final Color color, hit;
  final int? selected;
  final ValueChanged<int>? onDay;
  const MonthBarChart({
    super.key,
    required this.values,
    required this.days,
    required this.color,
    required this.hit,
    this.goal,
    this.selected,
    this.onDay,
  });

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final day = selected;
    String read(int? n) => n == null
        ? shellLabel(context, 'chartPickDay')
        : shellLabel(context, 'chartDay')
              .replaceAll('{n}', '$n')
              .replaceAll(
                '{v}',
                values[n] == null
                    ? shellLabel(context, 'historyDayEmpty')
                    : '${values[n]!.round()}',
              );
    final next = day == null ? 1 : (day < days ? day + 1 : null);
    final previous = day == null ? days : (day > 1 ? day - 1 : null);
    // A day is about 9 px wide: with a screen reader or a switch, the chart
    // is a slider that goes one day at a time and says its value.
    return Semantics(
      container: true,
      slider: onDay != null,
      excludeSemantics: true,
      value: read(day),
      increasedValue: onDay == null || next == null ? null : read(next),
      decreasedValue: onDay == null || previous == null ? null : read(previous),
      onIncrease: onDay == null || next == null ? null : () => onDay!(next),
      onDecrease: onDay == null || previous == null
          ? null
          : () => onDay!(previous),
      child: LayoutBuilder(
        builder: (context, box) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: onDay == null
              ? null
              : (d) {
                  final w = box.maxWidth / days;
                  onDay!(
                    (d.localPosition.dx / w).floor().clamp(0, days - 1) + 1,
                  );
                },
          child: TweenAnimationBuilder<double>(
            key: ValueKey(Object.hashAll([days, ...values.keys])),
            tween: Tween(begin: still ? 1 : 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) => CustomPaint(
              size: Size(box.maxWidth, 140),
              painter: _BarPainter(
                values: values,
                days: days,
                goal: goal,
                color: color,
                hit: hit,
                selected: selected,
                progress: t,
                muted: context.tf.muted,
                soft: context.tf.soft,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  final Map<int, num> values;
  final int days;
  final num? goal;
  final Color color, hit, muted, soft;
  final int? selected;
  final double progress;
  _BarPainter({
    required this.values,
    required this.days,
    required this.goal,
    required this.color,
    required this.hit,
    required this.muted,
    required this.soft,
    required this.selected,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const bottom = 18.0, top = 6.0;
    final h = size.height - bottom - top;
    final w = size.width / days;
    final max = [
      ...values.values.map((v) => v.toDouble()),
      (goal ?? 0).toDouble() * 1.15,
      1.0,
    ].reduce(math.max);
    canvas.drawLine(
      Offset(0, top + h),
      Offset(size.width, top + h),
      Paint()..color = soft,
    );
    for (final e in values.entries) {
      final v = e.value.toDouble();
      if (v <= 0) continue;
      // Each bar grows a little after the one before.
      final local = ((progress * 1.4) - (e.key / days) * .4).clamp(0.0, 1.0);
      final bh = v / max * h * local;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH((e.key - 1) * w + w * .18, top + h - bh, w * .64, bh),
        Radius.circular(math.min(3, w * .3)),
      );
      final reached = goal != null && v >= goal!;
      canvas.drawRRect(
        rect,
        Paint()
          ..color = (reached ? hit : color).withValues(
            alpha: selected == null || selected == e.key ? 1 : .55,
          ),
      );
    }
    if (goal != null) {
      final gy = top + h - goal! / max * h;
      final dash = Paint()
        ..color = TrainForgeTheme.highlight
        ..strokeWidth = 1.5;
      for (var x = 0.0; x < size.width; x += 7) {
        canvas.drawLine(Offset(x, gy), Offset(x + 3.5, gy), dash);
      }
    }
    for (final d in [..._labelDays, days]) {
      final tp = _text('$d', muted);
      tp.paint(
        canvas,
        Offset(
          ((d - .5) * w - tp.width / 2).clamp(0, size.width - tp.width),
          size.height - tp.height,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.progress != progress ||
      old.values != values ||
      old.selected != selected;
}

/// Month calendar, Monday first: marked days in green, today outlined.
class MonthCalendar extends StatelessWidget {
  final Month month;
  final Set<int> marked;
  final int? today;
  const MonthCalendar({
    super.key,
    required this.month,
    required this.marked,
    this.today,
  });
  @override
  Widget build(BuildContext context) {
    final lead = month.first.weekday - 1;
    final rows = ((lead + month.days) / 7).ceil();
    final local = MaterialLocalizations.of(context);
    // narrowWeekdays starts on Sunday.
    final names = [for (var i = 1; i <= 7; i++) local.narrowWeekdays[i % 7]];
    final green = context.tf.primary;
    return Column(
      spacing: 5,
      children: [
        Row(
          spacing: 5,
          children: [
            for (final n in names)
              Expanded(
                child: Text(
                  n,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: context.tf.muted),
                ),
              ),
          ],
        ),
        for (var r = 0; r < rows; r++)
          Row(
            spacing: 5,
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final n = r * 7 + c - lead + 1;
                      if (n < 1 || n > month.days) {
                        return const AspectRatio(aspectRatio: 1);
                      }
                      final on = marked.contains(n);
                      return AspectRatio(
                        aspectRatio: 1,
                        child: Container(
                          alignment: Alignment.center,
                          decoration: ShapeDecoration(
                            color: on ? green : context.tf.soft,
                            shape: RoundedSuperellipseBorder(
                              borderRadius: BorderRadius.circular(9),
                              side: n == today
                                  ? BorderSide(
                                      color: TrainForgeTheme.highlight,
                                      width: 2,
                                    )
                                  : BorderSide.none,
                            ),
                          ),
                          child: FittedBox(
                            child: Text(
                              // The colour says it to the eyes only.
                              semanticsLabel: on
                                  ? '$n, ${shellLabel(context, 'calendarTrained')}'
                                  : null,
                              '$n',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: on
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: on
                                    ? context.tf.onPrimary
                                    : context.tf.muted,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
