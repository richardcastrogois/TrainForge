import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';

/// WCAG contrast of the palette: words need 4.5 on every colour they are
/// written on, in the light and in the dark theme.
void main() {
  double contrast(Color a, Color b) {
    final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05;
    return math.max(x, y) / math.min(x, y);
  }

  for (final (name, p) in [
    ('light', TrainForgeColors.light),
    ('dark', TrainForgeColors.dark),
  ]) {
    test('$name theme keeps words readable', () {
      final cards = {
        'background': p.background,
        'surface': p.surface,
        'soft': p.soft,
        'navSurface': p.navSurface,
        'accent': p.accent,
        'nutrition': p.nutrition,
        'blue': p.blue,
        'yellow': p.yellow,
        'pink': p.pink,
      };
      final failures = <String>[];
      void check(String what, Color words, Color under, [double min = 4.5]) {
        final c = contrast(words, under);
        if (c < min) failures.add('$what ${c.toStringAsFixed(2)}');
      }

      for (final MapEntry(:key, :value) in cards.entries) {
        check('ink on $key', p.ink, value);
      }
      for (final key in ['background', 'surface', 'soft', 'navSurface']) {
        check('muted on $key', p.muted, cards[key]!);
        check('primary on $key', p.primary, cards[key]!);
      }
      for (final key in ['nutrition', 'blue', 'yellow', 'pink']) {
        check('cardMuted on $key', p.cardMuted, cards[key]!);
      }
      check('onPrimary', p.onPrimary, p.primary);
      check('warningInk', p.warningInk, p.surface);
      check('waterInk', p.waterInk, p.waterSoft);
      check('water icon', p.water, p.surface, 3);
      check('dangerInk', p.dangerInk, p.dangerSoft);
      expect(failures, isEmpty);
    });
  }
}
