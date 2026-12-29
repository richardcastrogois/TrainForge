import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/body/domain/body.dart';
import 'package:trainforge/features/body/presentation/body_views.dart'
    show underAdult;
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

  test('only a birth year that is surely 19 counts as adult', () {
    final january = DateTime(2026, 1, 10);
    OnboardingProfile born(int year) => OnboardingProfile(
      birthYear: year,
      bodyReference: 'female',
      heightCm: 165,
      activity: 'inactive',
      weighIns: [WeighIn(january, 60)],
    );
    // Born in December 2007: "19" by the year, still 18.
    expect(energyOf(born(2007), january), isNull);
    expect(underAdult(born(2007), january), isTrue);
    expect(energyOf(born(2006), january), isNotNull);
    expect(underAdult(born(2006), january), isFalse);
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

  test('splits: PAT middle, ready ways, own way with − / +', () {
    final kinds = mealKinds(4);
    final pat = mealShares(kinds);
    expect(pat['lunch']! > pat['breakfast']!, isTrue);
    expect(pat.values.fold<double>(0, (a, b) => a + b), closeTo(1, 1e-9));
    final light = mealShares(kinds, split: 'lightDinner');
    expect(light['lunch'], closeTo(.40, 1e-9));
    expect(light['dinner'], closeTo(.20, 1e-9));
    final percents = sharePercents(pat);
    expect(percents.values.fold<int>(0, (a, b) => a + b), 100);
    final more = nudgeShare(percents, 'breakfast', 1);
    expect(more['breakfast'], percents['breakfast']! + 5);
    expect(more.values.fold<int>(0, (a, b) => a + b), 100);
    // Never under 5%.
    final low = {
      'breakfast': 5,
      'lunch': 45,
      'afternoonSnack': 5,
      'dinner': 45,
    };
    expect(nudgeShare(low, 'breakfast', -1), low);
    final custom = mealShares(kinds, split: 'custom', custom: low);
    expect(custom['lunch'], closeTo(.45, 1e-9));
    // Own split: one number per meal; PAT: the range.
    expect(mealTarget('dinner', 2020, light, pat: false), (400, 400));
    expect(mealTarget('dinner', 2020, pat, pat: true), (580, 770));
  });

  testWidgets('card opens Energia do dia; the gear changes the split', (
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
        birthYear: 1996,
        activity: 'inactive',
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
    // 30 years old in 2026: the same woman worked out above.
    expect(find.text('cerca de 2.020 kcal'), findsOneWidget);
    await t.tap(find.byType(EnergyCard));
    await t.pumpAndSettle();
    expect(find.textContaining('Padrão'), findsOneWidget);
    // The ready ways live behind the gear, not on the page.
    expect(find.text('Jantar leve'), findsNothing);
    await t.tap(find.byTooltip('Ajustes desta tela'));
    await t.pumpAndSettle();
    await t.tap(find.text('Divisão do dia'));
    await t.pumpAndSettle();
    await t.tap(find.text('Jantar leve'));
    await t.pump();
    await t.tap(find.text('Salvar'));
    await t.pumpAndSettle();
    expect(c.profile('a')!.mealSplit, 'lightDinner');
  });

  testWidgets(
    'Energia do dia and its questions fit a 320 px phone with 2× text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final c = OnboardingController(store: MemoryOnboardingStore());
      await c.save(
        'a',
        OnboardingProfile(
          bodyReference: 'male',
          heightCm: 178,
          birthYear: 1986,
          activity: 'active',
          foodGoal: 'ganhar',
          weighIns: [WeighIn(DateTime(2026, 11, 30), 80)],
        ),
      );
      for (final page in const [
        EnergyPage(),
        EnergyQuestionsPage(steps: ['year', 'activity', 'split']),
      ]) {
        await t.pumpWidget(
          MaterialApp(
            locale: const Locale('pt', 'BR'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: TrainForgeTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: LegalScope(
              controller: _Health(),
              child: OnboardingScope(
                controller: c,
                accountId: 'a',
                child: page,
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: '$page');
      }
    },
  );
}
