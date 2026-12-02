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

/// "Seu jeito de comer": first "Tem algo que você não come?"; "Como de
/// tudo" folds the card to one line, "Sim" shows the marks. The marks only
/// flag the meal plans; nothing is hidden or blocked.
class EatingStyleCard extends StatelessWidget {
  /// In the quick settings: the question stays open after a "no".
  final bool expanded;
  const EatingStyleCard({super.key, this.expanded = false});

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final scope = OnboardingScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    final chosen = scope.profile?.eatingStyle ?? const <String>{};
    final answer = scope.profile?.restrictAnswer;
    if (answer == false && !expanded) {
      return _Answered(
        text: '🍽️ ${l('styleAll')}',
        onChange: () => scope.answerRestricts(null),
      );
    }
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          _Question('🍽️ ${l('styleAsk')}'),
          _YesNo(
            no: l('styleAll'),
            yes: l('answerYes'),
            value: answer,
            onAnswer: scope.answerRestricts,
          ),
          if (answer == true) ...[
            _Hint(l('stylePick'), strong: true),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final s in eatingStyles)
                  _Chip(
                    label: '${_styleIcons[s]} ${l('style_$s')}',
                    on: chosen.contains(s),
                    onTap: (on) => scope.saveEatingStyle({
                      ...chosen.where((x) => x != s),
                      if (on) s,
                    }),
                  ),
              ],
            ),
            _Hint(l('styleNote')),
          ] else
            _Hint(l('styleAskHint')),
        ],
      ),
    );
  }
}

/// Fasting: first "Você faz jejum?"; "Não" folds the card to one line,
/// "Sim" shows the kinds and the hours. Inside the window the app does not
/// ask for meals or water.
class FastingCard extends StatelessWidget {
  final DateTime Function() now;

  /// In the quick settings: the question stays open after a "no".
  final bool expanded;
  const FastingCard({
    super.key,
    this.now = DateTime.now,
    this.expanded = false,
  });

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final scope = OnboardingScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    final p = scope.profile;
    final kind = p?.fastKind;
    final answer = p?.fastAnswer;
    final from = p?.fastFrom ?? '04:40', to = p?.fastTo ?? '18:00';
    final active = fastingAt(kind, from, to, now());
    if (answer == false && !expanded) {
      return _Answered(
        text: '🌙 ${l('fastNone')}',
        color: _fastBlue,
        onChange: () => scope.answerFasts(null),
      );
    }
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
      color: _fastBlue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          _Question(
            active
                ? '${_fastIcons[kind]} ${l('fastNow').replaceAll('{t}', fmt(to))}'
                : '🌙 ${l('fastAsk')}',
          ),
          _YesNo(
            no: l('answerNo'),
            yes: l('answerYes'),
            value: answer,
            onAnswer: scope.answerFasts,
          ),
          if (answer == true) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final k in fastKinds)
                  _Chip(
                    label: '${_fastIcons[k]} ${l('fast_$k')}',
                    on: kind == k,
                    onTap: (on) =>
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
            _Hint(l('fastNote')),
          ] else
            _Hint(l('fastAskHint')),
        ],
      ),
    );
  }
}

const _fastBlue = Color(0xffe8eef6);

class _Question extends StatelessWidget {
  final String text;
  const _Question(this.text);
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
  );
}

class _Hint extends StatelessWidget {
  final String text;
  final bool strong;
  const _Hint(this.text, {this.strong = false});
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 12,
      fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
      color: context.tf.muted,
    ),
  );
}

/// Two answers side by side; the chosen one is filled.
class _YesNo extends StatelessWidget {
  final String no, yes;
  final bool? value;
  final ValueChanged<bool> onAnswer;
  const _YesNo({
    required this.no,
    required this.yes,
    required this.value,
    required this.onAnswer,
  });
  @override
  Widget build(BuildContext context) {
    Widget answer(String label, bool v) {
      final on = value == v;
      final child = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
      return Expanded(
        child: Semantics(
          selected: on,
          child: on
              ? FilledButton(onPressed: () => onAnswer(v), child: child)
              : OutlinedButton(
                  onPressed: () => onAnswer(v),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: context.tf.surface,
                  ),
                  child: child,
                ),
        ),
      );
    }

    return Row(spacing: 8, children: [answer(no, false), answer(yes, true)]);
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool on;
  final ValueChanged<bool> onTap;
  const _Chip({required this.label, required this.on, required this.onTap});
  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(label),
    selected: on,
    showCheckmark: false,
    selectedColor: context.tf.primary,
    labelStyle: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: on ? context.tf.onPrimary : context.tf.primary,
    ),
    onSelected: onTap,
  );
}

/// A "no" answer, folded to one line with "Mudar".
class _Answered extends StatelessWidget {
  final String text;
  final Color? color;
  final VoidCallback onChange;
  const _Answered({required this.text, required this.onChange, this.color});
  @override
  Widget build(BuildContext context) => _Card(
    color: color,
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        TextButton(
          onPressed: onChange,
          child: Text(shellLabel(context, 'answerChange')),
        ),
      ],
    ),
  );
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
