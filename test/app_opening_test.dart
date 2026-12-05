import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/core/motion/app_motion.dart';
import 'package:trainforge/shared/widgets/app_opening.dart';

class _Counted extends StatefulWidget {
  const _Counted();
  static int created = 0;
  @override
  State<_Counted> createState() => _CountedState();
}

class _CountedState extends State<_Counted> {
  @override
  void initState() {
    super.initState();
    _Counted.created++;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

void main() {
  testWidgets('the screen under the opening is not rebuilt when it ends', (
    tester,
  ) async {
    AppMotion.ambient = true;
    AppOpening.shown = false;
    _Counted.created = 0;
    addTearDown(() => AppMotion.ambient = false);
    await tester.pumpWidget(
      const MaterialApp(
        home: AppOpening(label: 'Preparando', child: _Counted()),
      ),
    );
    // Hold (2 s), flight (0,8 s) and exit (1,1 s), with margin.
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Preparando'), findsNothing);
    expect(_Counted.created, 1);
  });
}
