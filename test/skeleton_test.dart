import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/shared/widgets/skeleton.dart';

double _opacity(WidgetTester t) => t
    .widget<AnimatedOpacity>(
      find.descendant(
        of: find.byType(Skeleton),
        matching: find.byType(AnimatedOpacity),
      ),
    )
    .opacity;

Widget _app(Widget child, {bool still = false}) => MaterialApp(
  theme: TrainForgeTheme.light,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: still),
    child: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

void main() {
  testWidgets('a fast load never shows the skeleton', (t) async {
    await t.pumpWidget(_app(const SkeletonList(label: 'Consultando')));
    expect(_opacity(t), 0);
    await t.pump(const Duration(milliseconds: 300));
    expect(_opacity(t), 0);
    // The data arrived: the skeleton leaves before it was ever drawn.
    await t.pumpWidget(_app(const Text('Pronto')));
    expect(find.byType(Skeleton), findsNothing);
  });

  testWidgets('a slow load shows the shapes and names the wait', (t) async {
    final semantics = t.ensureSemantics();
    await t.pumpWidget(_app(const SkeletonPage(label: 'Consultando')));
    await t.pump(const Duration(milliseconds: 450));
    expect(_opacity(t), 1);
    expect(find.bySemanticsLabel('Consultando'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('reduced motion keeps the skeleton still', (t) async {
    await t.pumpWidget(
      _app(const SkeletonText(label: 'Consultando'), still: true),
    );
    await t.pump(const Duration(milliseconds: 450));
    // No endless pulse: the frame settles.
    await t.pumpAndSettle();
    expect(_opacity(t), 1);
  });
}
