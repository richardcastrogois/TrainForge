import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/history/presentation/month_widgets.dart';
import 'package:trainforge/shared/widgets/main_action.dart';
import 'package:trainforge/shared/widgets/quick_settings.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + .05) / ((x > y ? y : x) + .05);
}

void main() {
  Widget app(Widget child) => MaterialApp(
    locale: const Locale('pt', 'BR'),
    theme: TrainForgeTheme.light,
    home: Scaffold(body: child),
  );

  testWidgets('main buttons can be pressed by assistive tools, once', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    var saved = 0, opened = 0;
    await t.pumpWidget(
      app(
        Column(
          children: [
            MainAction(
              label: 'Salvar',
              icon: Icons.check,
              onPressed: () => saved++,
            ),
            const MainAction(
              label: 'Parado',
              icon: Icons.check,
              onPressed: null,
            ),
            SettingsGearButton(onPressed: () => opened++),
          ],
        ),
      ),
    );
    expect(
      t.getSemantics(find.bySemanticsLabel('Salvar')),
      isSemantics(isButton: true, hasTapAction: true, isEnabled: true),
    );
    t.semantics.tap(find.semantics.byLabel('Salvar'));
    expect(saved, 1);
    expect(
      t.getSemantics(find.bySemanticsLabel('Parado')),
      isSemantics(isButton: true, hasTapAction: false, isEnabled: false),
    );
    t.semantics.tap(find.semantics.byLabel('Ajustes desta tela'));
    expect(opened, 1);
    handle.dispose();
  });

  testWidgets('the month chart goes one day at a time without aiming', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    int? day = 30;
    await t.pumpWidget(
      app(
        StatefulBuilder(
          builder: (context, set) => MonthBarChart(
            values: const {29: 1200, 30: 800},
            days: 30,
            color: Colors.green,
            hit: Colors.green,
            selected: day,
            onDay: (d) => set(() => day = d),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final chart = find.semantics.byValue('Dia 30: 800');
    expect(chart, findsOne);
    expect(
      chart.evaluate().single.getSemanticsData().hasAction(
        SemanticsAction.increase,
      ),
      isFalse,
      reason: 'the month ends there',
    );
    t.semantics.decrease(chart);
    await t.pumpAndSettle();
    expect(day, 29);
    t.semantics.decrease(find.semantics.byValue('Dia 29: 1200'));
    await t.pumpAndSettle();
    expect(find.semantics.byValue(RegExp('Dia 28: Nada')), findsOne);
    handle.dispose();
  });

  test('small text reads on every surface, light and dark', () {
    for (final p in [TrainForgeColors.light, TrainForgeColors.dark]) {
      for (final under in [p.surface, p.background, p.soft]) {
        final warning = Color.alphaBlend(
          TrainForgeTheme.highlight.withValues(alpha: .16),
          under,
        );
        expect(_contrast(p.muted, under), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.muted, warning), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.warningInk, under), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.warningInk, warning), greaterThanOrEqualTo(4.5));
      }
    }
  });
}
