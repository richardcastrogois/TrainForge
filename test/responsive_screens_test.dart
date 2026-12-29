import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/body/domain/body.dart';
import 'package:trainforge/features/body/domain/measures.dart';
import 'package:trainforge/features/body/presentation/body_views.dart';
import 'package:trainforge/features/body/presentation/measures_views.dart';
import 'package:trainforge/features/food_reference/domain/food_reference.dart';
import 'package:trainforge/features/legal/legal_controller.dart';
import 'package:trainforge/features/nutrition/domain/food_goals.dart';
import 'package:trainforge/features/nutrition/presentation/meal_plan_page.dart';
import 'package:trainforge/features/nutrition/presentation/meals_today_page.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/l10n/generated/app_localizations.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';

class _Health extends LegalController {
  @override
  bool? healthGranted(String accountId) => true;
}

class _NoFoods implements FoodRepository {
  @override
  Future<FoodPageData> list({
    String q = '',
    String sourceId = '',
    String? cursor,
  }) async => FoodPageData.fromJson({'items': []});
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Small, common and large phones (logical pixels) with normal, large and
/// very large text: nothing may overflow and no title may break a word.
const widths = [320.0, 360.0, 411.0];
const scales = [1.0, 1.3, 2.0];

final measured = OnboardingProfile(
  heightCm: 170,
  bodyReference: 'female',
  measureFull: true,
  weighIns: [
    WeighIn(DateTime(2026, 11, 1), 60),
    WeighIn(DateTime(2026, 11, 30), 59),
  ],
  measures: [
    Measurement(DateTime(2026, 11, 1), {
      for (final s in MeasureSite.values) s: 40.5,
    }),
    Measurement(DateTime(2026, 11, 30), {
      for (final s in MeasureSite.values) s: 88.5,
    }),
  ],
);

Future<void> render(
  WidgetTester t,
  double width,
  double scale,
  Widget page, {
  OnboardingProfile profile = const OnboardingProfile(),
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = Size(width, 720);
  addTearDown(t.view.reset);
  final onboarding = OnboardingController(store: MemoryOnboardingStore());
  await onboarding.save('a', profile);
  await t.pumpWidget(
    MaterialApp(
      locale: const Locale('pt', 'BR'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: TrainForgeTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: LegalScope(
        controller: _Health(),
        child: OnboardingScope(
          controller: onboarding,
          accountId: 'a',
          child: page,
        ),
      ),
    ),
  );
  await t.pump(const Duration(seconds: 1));
}

Widget scroll(Widget child) => Scaffold(
  body: ListView(padding: const EdgeInsets.all(24), children: [child]),
);

void main() {
  final screens = <String, (Widget, OnboardingProfile)>{
    'title with Histórico': (
      scroll(
        PageTitle(
          title: 'Alimentação',
          style: TrainForgeTheme.light.textTheme.headlineLarge,
          onHistory: () {},
        ),
      ),
      const OnboardingProfile(),
    ),
    'measures: pick a silhouette': (
      scroll(const MeasuresCard()),
      const OnboardingProfile(),
    ),
    'measures: full, with values': (scroll(const MeasuresCard()), measured),
    'measures: new measurement (empty boxes)': (
      scroll(const MeasuresCard()),
      const OnboardingProfile(bodyReference: 'male', measureFull: true),
    ),
    'measures history': (scroll(const MeasuresHistoryView()), measured),
    'measure day': (MeasureDayPage(day: DateTime(2026, 11, 30)), measured),
    'compare measures': (const MeasureComparePage(), measured),
    'body page': (BodyPage(now: () => DateTime(2026, 11, 30)), measured),
    'meals today': (
      MealsTodayPage(
        goal: FoodGoal.gainMuscle,
        diary: null,
        now: () => DateTime(2026, 11, 30, 12),
        openPlate: null,
        openDiary: () {},
      ),
      const OnboardingProfile(),
    ),
    'meal plan': (
      MealPlanPage(
        kind: 'lunch',
        record: (_, _) async {},
        repository: _NoFoods(),
      ),
      const OnboardingProfile(),
    ),
  };
  for (final entry in screens.entries) {
    for (final width in widths) {
      for (final scale in scales) {
        testWidgets('${entry.key} fits ${width.round()}px at text ${scale}x', (
          t,
        ) async {
          await render(
            t,
            width,
            scale,
            entry.value.$1,
            profile: entry.value.$2,
          );
          expect(t.takeException(), isNull);
        });
      }
    }
  }
}
