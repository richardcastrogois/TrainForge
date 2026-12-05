import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/features/nutrition/presentation/eating_style_cards.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/l10n/generated/app_localizations.dart';

void main() {
  Future<OnboardingController> pump(WidgetTester t, Locale locale) async {
    final c = OnboardingController(store: MemoryOnboardingStore());
    await c.load('a');
    await t.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: OnboardingScope(
            controller: c,
            accountId: 'a',
            child: const SingleChildScrollView(
              child: Column(children: [HomeFoodsCard(), FoodPackCard()]),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    return c;
  }

  testWidgets('outside pt-BR the person picks a regional pack', (t) async {
    final c = await pump(t, const Locale('en'));
    expect(find.text('Is a region of Brazil your home food?'), findsNothing);
    expect(
      find.textContaining('already includes the Brazil base'),
      findsOneWidget,
    );
    await t.tap(find.text('Europe'));
    await t.pumpAndSettle();
    expect(c.profile('a')!.foodPack, 'europe');
    expect(find.textContaining('Europe pack in preparation'), findsOneWidget);
  });

  testWidgets('pt-PT also gets the pack, not the Brazilian regions', (t) async {
    await pump(t, const Locale('pt', 'PT'));
    expect(find.text('Europa'), findsOneWidget);
    expect(find.text('Nordeste'), findsNothing);
  });

  testWidgets('in pt-BR only the Brazilian regions appear', (t) async {
    await pump(t, const Locale('pt', 'BR'));
    expect(find.text('Nordeste'), findsOneWidget);
    expect(find.text('Europa'), findsNothing);
  });
}
