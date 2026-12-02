import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/body/domain/body.dart';
import 'package:trainforge/features/legal/legal_controller.dart';
import 'package:trainforge/features/nutrition/domain/energy.dart';
import 'package:trainforge/features/nutrition/presentation/energy_views.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/l10n/generated/app_localizations.dart';

class _Health extends LegalController {
  @override
  bool? healthGranted(String accountId) => true;
}

void main() {
  test('NASEM 2023 Table S-3, worked by hand', () {
    // 584.90 − 7.01×30 + 5.72×165 + 11.71×60 = 2021.0
    final woman = dayEnergy(
      body: 'female',
      age: 30,
      heightCm: 165,
      weightKg: 60,
      activity: 'inactive',
    )!;
    expect(woman.kcal, 2020);
    expect(woman.error, 246);
    // 1004.82 − 10.83×40 + 6.52×178 + 15.91×80 = 3004.98
    final man = dayEnergy(
      body: 'male',
      age: 40,
      heightCm: 178,
      weightKg: 80,
      activity: 'active',
    )!;
    expect(man.kcal, 3000);
    expect(man.error, 339);
    // "Não sei": middle of 2346.67 (men) and 2021.0 (women) = 2183.8
    final middle = dayEnergy(
      body: 'neutral',
      age: 30,
      heightCm: 165,
      weightKg: 60,
      activity: 'inactive',
    )!;
    expect(middle.kcal, 2180);
    expect(middle.error, 339);
  });

  test('nothing is guessed: missing data or under 19 gives no number', () {
    DayEnergy? e({String? body = 'female', int? age = 30, String? act}) =>
        dayEnergy(
          body: body,
          age: age,
          heightCm: 165,
          weightKg: 60,
          activity: act ?? 'inactive',
        );
    expect(e(body: null), isNull);
    expect(e(age: null), isNull);
    expect(e(age: 18), isNull);
    expect(e(act: 'athlete'), isNull);
    expect(e(age: 19), isNotNull);
  });

  test('PAT split: smaller meals 15–20%, main meals 30–40%', () {
    expect(mealRange('breakfast', 2020), (300, 400));
    expect(mealRange('afternoonSnack', 2020), (300, 400));
    expect(mealRange('lunch', 2020), (610, 810));
    expect(mealRange('dinner', 2020), (610, 810));
  });

  test('birth year and activity survive a round trip', () {
    const p = OnboardingProfile(birthYear: 1990, activity: 'lowActive');
    final back = OnboardingProfile.fromJson(p.toJson());
    expect(back.birthYear, 1990);
    expect(back.activity, 'lowActive');
    final bad = OnboardingProfile.fromJson({
      'birthYear': 1700,
      'activity': 'x',
    });
    expect(bad.birthYear, isNull);
    expect(bad.activity, isNull);
    expect(ageFrom(1990, DateTime(2026, 12, 1)), 36);
  });

  testWidgets('the card asks, the sheet saves, then the number shows', (
    t,
  ) async {
    t.view.physicalSize = const Size(400, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final c = OnboardingController(store: MemoryOnboardingStore());
    await c.save(
      'a',
      OnboardingProfile(
        bodyReference: 'female',
        heightCm: 165,
        weighIns: [WeighIn(DateTime(2026, 11, 30), 60)],
      ),
    );
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: TrainForgeTheme.light,
        home: LegalScope(
          controller: _Health(),
          child: OnboardingScope(
            controller: c,
            accountId: 'a',
            child: Scaffold(body: EnergyCard(now: () => DateTime(2026, 12, 1))),
          ),
        ),
      ),
    );
    expect(find.text('⚡ Quanto comer em cada refeição?'), findsOneWidget);
    expect(
      find.textContaining('Falta: ano de nascimento, nível de atividade.'),
      findsOneWidget,
    );
    await t.tap(find.byType(EnergyCard));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('energy-year')), '1996');
    await t.tap(find.text('O básico do dia'));
    await t.pump();
    await t.tap(find.text('Salvar'));
    await t.pumpAndSettle();
    // 30 years old in 2026: the same woman worked out above.
    expect(find.text('cerca de 2.020 kcal'), findsOneWidget);
    expect(find.textContaining('± 246 kcal'), findsOneWidget);
  });
}
