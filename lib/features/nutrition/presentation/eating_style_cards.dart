import 'package:flutter/material.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/nutrition/domain/eating_style.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';

const _styleIcons = {
  'no_pork': '🐖',
  'vegetarian': '🥗',
  'vegan': '🌱',
  'halal': '✅',
  'kosher': '✅',
  'no_seafood': '🦐',
  'no_red_meat': '🥩',
};

const _fastIcons = {'ramadan': '🌙', 'lent': '✝️', 'own': '⏱'};

/// "Seu jeito de comer": chips that only mark the meal plans; nothing is
/// hidden or blocked.
class EatingStyleCard extends StatelessWidget {
  const EatingStyleCard({super.key});

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final scope = OnboardingScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    final chosen = scope.profile?.eatingStyle ?? const <String>{};
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '🍽 ${l('styleTitle')}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              if (chosen.isNotEmpty)
                _Pill(l('styleActive').replaceAll('{n}', '${chosen.length}')),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in eatingStyles)
                FilterChip(
                  label: Text('${_styleIcons[s]} ${l('style_$s')}'),
                  selected: chosen.contains(s),
                  showCheckmark: false,
                  selectedColor: context.tf.primary,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: chosen.contains(s)
                        ? context.tf.onPrimary
                        : context.tf.primary,
                  ),
                  onSelected: (on) => scope.saveEatingStyle({
                    ...chosen.where((x) => x != s),
                    if (on) s,
                  }),
                ),
            ],
          ),
          Text(
            l('styleNote'),
            style: TextStyle(fontSize: 12, color: context.tf.muted),
          ),
        ],
      ),
    );
  }
}

/// Fasting: the kind and the hours the person sets; inside the window the
/// app does not ask for meals or water.
class FastingCard extends StatelessWidget {
  final DateTime Function() now;
  const FastingCard({super.key, this.now = DateTime.now});

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final scope = OnboardingScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    final p = scope.profile;
    final kind = p?.fastKind;
    final from = p?.fastFrom ?? '04:40', to = p?.fastTo ?? '18:00';
    final active = fastingAt(kind, from, to, now());
    Future<void> pick(bool start) async {
      final current = minutesOf(start ? from : to) ?? 0;
      final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      );
      if (t == null) return;
      final text =
          '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
      await scope.saveFast(
        kind ?? 'own',
        start ? text : from,
        start ? to : text,
      );
    }

    String fmt(String hhmm) {
      final m = minutesOf(hhmm) ?? 0;
      return MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay(hour: m ~/ 60, minute: m % 60),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      );
    }

    return _Card(
      color: const Color(0xffe8eef6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(
            active
                ? '${_fastIcons[kind]} ${l('fastNow').replaceAll('{t}', fmt(to))}'
                : '🌙 ${l('fastTitle')}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final k in fastKinds)
                ChoiceChip(
                  label: Text('${_fastIcons[k]} ${l('fast_$k')}'),
                  selected: kind == k,
                  showCheckmark: false,
                  selectedColor: context.tf.primary,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: kind == k
                        ? context.tf.onPrimary
                        : context.tf.primary,
                  ),
                  onSelected: (on) =>
                      on ? scope.saveFast(k, from, to) : scope.clearFast(),
                ),
            ],
          ),
          if (kind != null)
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => pick(true),
                    child: Text('${l('fastFrom')} ${fmt(from)}'),
                  ),
                ),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => pick(false),
                    child: Text('${l('fastTo')} ${fmt(to)}'),
                  ),
                ),
              ],
            ),
          Text(
            l('fastNote'),
            style: TextStyle(fontSize: 12, color: context.tf.muted),
          ),
        ],
      ),
    );
  }
}

/// How a planned food fits the person's choices, as a small chip; nothing
/// when it fits or nothing was chosen.
class FitChip extends StatelessWidget {
  final String taco;
  const FitChip({super.key, required this.taco});
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final styles = OnboardingScope.maybeOf(context)?.profile?.eatingStyle;
    if (styles == null || styles.isEmpty) return const SizedBox.shrink();
    final worst = worstFit(styles, taco);
    if (worst == null) return const SizedBox.shrink();
    final conflict = worst.$1 == Fit.conflict;
    return Container(
      margin: const EdgeInsets.only(top: 3),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: conflict
            ? TrainForgeTheme.highlight.withValues(alpha: .16)
            : context.tf.soft,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        (conflict ? l('fitConflict') : l('fitUnknown')).replaceAll(
          '{s}',
          l('style_${worst.$2}'),
        ),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: conflict ? const Color(0xffb4520f) : context.tf.muted,
        ),
      ),
    );
  }
}

/// "Em jejum até 18:00" for the food page, or nothing outside the window.
class FastingPill extends StatelessWidget {
  final DateTime Function() now;
  const FastingPill({super.key, this.now = DateTime.now});
  @override
  Widget build(BuildContext context) {
    final p = OnboardingScope.maybeOf(context)?.profile;
    if (!fastingAt(p?.fastKind, p?.fastFrom, p?.fastTo, now())) {
      return const SizedBox.shrink();
    }
    final m = minutesOf(p!.fastTo) ?? 0;
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: m ~/ 60, minute: m % 60),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return _Pill(
      '${_fastIcons[p.fastKind]} ${shellLabel(context, 'fastShort').replaceAll('{t}', time)}',
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  const _Pill(this.text);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0xffe8eef6),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: Color(0xff1c4f83),
      ),
    ),
  );
}

class _Card extends StatelessWidget {
  final Widget child;
  final Color? color;
  const _Card({required this.child, this.color});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: color ?? context.tf.surface,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(18)),
    ),
    child: Padding(padding: const EdgeInsets.all(12), child: child),
  );
}
