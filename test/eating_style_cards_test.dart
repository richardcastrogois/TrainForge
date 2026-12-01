import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/features/nutrition/presentation/eating_style_cards.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';

void main() {
  Future<OnboardingController> pump(WidgetTester t) async {
    final c = OnboardingController(store: MemoryOnboardingStore());
    await c.load('a');
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: OnboardingScope(
            controller: c,
            accountId: 'a',
            child: ListView(
              children: [
                FastingCard(now: () => DateTime(2026, 12, 1, 10)),
                const EatingStyleCard(),
              ],
            ),
          ),
        ),
      ),
    );
    return c;
  }

  testWidgets('fasting asks first; "Não" folds and "Mudar" asks again', (
    t,
  ) async {
    final c = await pump(t);
    expect(find.text('🌙 Você faz jejum?'), findsOneWidget);
    expect(find.text('🌙 Ramadã'), findsNothing);
    await t.tap(find.text('Não'));
    await t.pumpAndSettle();
    expect(find.text('🌙 Sem jejum'), findsOneWidget);
    expect(c.profile('a')!.fasts, isFalse);
    await t.tap(find.text('Mudar').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Sim').first);
    await t.pumpAndSettle();
    expect(find.text('✝️ Quaresma'), findsOneWidget);
    await t.tap(find.text('⏱ Meu horário'));
    await t.pumpAndSettle();
    expect(c.profile('a')!.fastKind, 'own');
    // Back to "no" forgets the kind.
    await t.tap(find.text('Não'));
    await t.pumpAndSettle();
    expect(c.profile('a')!.fastKind, isNull);
    expect(find.text('🌙 Sem jejum'), findsOneWidget);
  });

  testWidgets('eating style asks first; "Como de tudo" folds to a line', (
    t,
  ) async {
    final c = await pump(t);
    expect(find.text('🍽️ Tem algo que você não come?'), findsOneWidget);
    expect(find.textContaining('Sem porco'), findsNothing);
    // The second "Sim" belongs to this card (the first is the fasting one).
    await t.tap(find.text('Sim').last);
    await t.pumpAndSettle();
    await t.tap(find.text('🐖 Sem porco'));
    await t.pumpAndSettle();
    expect(c.profile('a')!.eatingStyle, {'no_pork'});
    await t.tap(find.text('Como de tudo'));
    await t.pumpAndSettle();
    expect(c.profile('a')!.eatingStyle, isEmpty);
    expect(find.text('🍽️ Como de tudo'), findsOneWidget);
    // The answer survives a round trip.
    final back = OnboardingProfile.fromJson(c.profile('a')!.toJson());
    expect(back.restrictAnswer, isFalse);
  });
}
