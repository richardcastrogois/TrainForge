import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/shared/widgets/spotlight_tour.dart';

void main() {
  testWidgets('the tour walks every step and closes on the last', (t) async {
    var done = 0;
    await t.pumpWidget(
      MaterialApp(
        theme: TrainForgeTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (root) => Stack(
              children: [
                const Positioned(
                  top: 100,
                  left: 20,
                  child: SizedBox(
                    key: ValueKey('tour-today'),
                    width: 200,
                    height: 80,
                  ),
                ),
                const Positioned(
                  bottom: 20,
                  left: 0,
                  right: 0,
                  child: SizedBox(key: ValueKey('nav-tabs'), height: 60),
                ),
                Positioned.fill(
                  child: SpotlightTour(root: root, onDone: () => done++),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Este é o seu dia'), findsOneWidget);
    expect(find.text('1 / 6'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await t.tap(find.text('Próximo'));
      await t.pumpAndSettle();
    }
    // Targets that are missing (the "+" and the photo here) still show the
    // card, over a plain dark layer, instead of breaking the tour.
    expect(find.text('6 / 6'), findsOneWidget);
    await t.tap(find.text('Começar'));
    await t.pumpAndSettle();
    expect(done, 1);
  });
}
