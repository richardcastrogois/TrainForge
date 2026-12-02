import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/body/domain/body.dart';
import 'package:trainforge/features/body/domain/measures.dart';
import 'package:trainforge/features/body/presentation/body_views.dart';
import 'package:trainforge/features/legal/legal_controller.dart';
import 'package:trainforge/features/nutrition/presentation/daily_summary_controller.dart';
import 'package:trainforge/features/nutrition/presentation/food_board.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/l10n/generated/app_localizations.dart';
import 'package:trainforge/shared/widgets/evolution_preview.dart';
import 'package:trainforge/shared/widgets/figma_bottom_nav.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';
import 'package:trainforge/shared/widgets/product_overviews.dart';
import 'package:trainforge/shared/widgets/ui_scale.dart';

import 'nutrition_test.dart' show FakeNutrition;

/// Health data allowed, so the body card shows.
class _Health extends LegalController {
  @override
  bool? healthGranted(String accountId) => true;
}

/// Phones as the app sees them: size in logical pixels and the system bars
/// (status bar on top, 3-button navigation at the bottom). The A34 is the
/// author's phone; 360×780 is a common small phone of today.
const phones = {
  // Galaxy A34: 1080×2340 px at 450 dpi = 384×832 logical pixels.
  'A34 (384×832)': (Size(384, 832), 30.0, 48.0),
  'grande (411×891)': (Size(411, 891), 30.0, 48.0),
  'compacto (360×780)': (Size(360, 780), 24.0, 48.0),
};

/// How far the page runs past the screen, in logical pixels (0 = fits).
Future<double> overflow(
  WidgetTester t,
  (Size, double, double) phone,
  Widget page, {
  OnboardingProfile profile = const OnboardingProfile(),
}) async {
  final (size, top, bottom) = phone;
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  t.view.padding = FakeViewPadding(top: top, bottom: bottom);
  t.view.viewPadding = FakeViewPadding(top: top, bottom: bottom);
  addTearDown(t.view.reset);
  final onboarding = OnboardingController(store: MemoryOnboardingStore());
  await onboarding.save('a', profile);
  await t.pumpWidget(
    MaterialApp(
      locale: const Locale('pt', 'BR'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: TrainForgeTheme.light,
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
  await t.pump(const Duration(seconds: 2));
  return t
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position
      .maxScrollExtent;
}

/// A shell tab: floating header on top, the floating bar at the bottom.
Widget tab(Widget content) => Scaffold(
  body: SafeArea(
    // As in the shell: the tabs and the bottom bar grow with the phone.
    child: UiScaleArea(
      child: Builder(
        builder: (context) => FloatingHeaderInset(
          top: FigmaHeader.height,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: EdgeInsets.only(
                bottom: (FigmaBottomNav.height + 16) * UiScale.of(context),
              ),
            ),
            child: content,
          ),
        ),
      ),
    ),
  ),
);

/// Share of the room above the bottom bar that [finder] fills, from the
/// top of the body (0–1).
double filled(WidgetTester t, (Size, double, double) phone, Finder finder) {
  final (size, top, bottom) = phone;
  final body = Size(size.width, size.height - top - bottom);
  final f = UiScale.forBody(body);
  final barTop = size.height - bottom - (FigmaBottomNav.height + 16) * f;
  return (t.getBottomLeft(finder.first).dy - top) / (barTop - top);
}

final now = DateTime(2026, 11, 28, 12);
final used = EvolutionData(
  streakDays: 5,
  minutes: 312,
  sets: 96,
  kcal: 1840,
  waterMl: 1200,
  dayScores: {for (var n = 1; n <= 28; n++) n: (n % 4) / 3},
);
final weighed = OnboardingProfile(
  heightCm: 170,
  weighIns: [
    WeighIn(DateTime(2026, 11, 14), 59.6),
    WeighIn(DateTime(2026, 11, 28), 59),
  ],
  // The BMI shows only with the waist measured.
  measures: [
    Measurement(DateTime(2026, 11, 28), {MeasureSite.waist: 70}),
  ],
);

// Same rule as EvolutionPage: short phones skip the intro line.
Widget evolution(EvolutionData data) => tab(
  Builder(
    builder: (context) => FigmaContent(
      title: 'Evolução',
      onHistory: () {},
      subtitle: MediaQuery.sizeOf(context).height < 860
          ? ''
          : 'Seu histórico de treinos e refeições.',
      children: [
        EvolutionPreview(
          now: () => now,
          data: data,
          body: const BodyCard(),
          onHistory: (_) {},
        ),
      ],
    ),
  ),
);

void main() {
  // The app's own font, so text wraps as on the phone (the test font is
  // wider and would wrap sooner).
  setUpAll(() async {
    await (FontLoader('Inter')
          ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Inter-Bold.ttf')))
        .load();
  });

  void still(WidgetTester t) {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  for (final MapEntry(key: name, value: phone) in phones.entries) {
    testWidgets('Evolução em uso cabe sem rolar: $name', (t) async {
      still(t);
      expect(await overflow(t, phone, evolution(used), profile: weighed), 0);
      // No empty band at the bottom either: the board reaches near the bar.
      final share = filled(t, phone, find.byType(EvolutionPreview));
      expect(share, inInclusiveRange(.85, 1.0), reason: '$share');
    });
    testWidgets('Evolução de conta nova cabe sem rolar: $name', (t) async {
      still(t);
      expect(await overflow(t, phone, evolution(EvolutionData.empty)), 0);
    });
    testWidgets('Alimentação com objetivo cabe sem rolar: $name', (t) async {
      still(t);
      final daily = DailySummaryController(
        repository: FakeNutrition(),
        accountId: 'a',
        currentAccountId: () => 'a',
      );
      addTearDown(daily.dispose);
      await daily.load();
      expect(
        await overflow(
          t,
          phone,
          tab(
            DailyOverview(
              controller: daily,
              name: 'Pessoa',
              food: true,
              openNutrition: () {},
              openCatalog: () {},
              openActivity: () {},
              openVoice: () {},
              openPhoto: () {},
            ),
          ),
          profile: const OnboardingProfile(foodGoal: 'ganhar', weightKg: 70),
        ),
        0,
      );
      final share = filled(t, phone, find.byType(FoodBoard));
      expect(share, inInclusiveRange(.85, 1.0), reason: '$share');
    });
  }

  testWidgets('Corpo: média no gráfico e no IMC, sem os dois cards', (t) async {
    still(t);
    await overflow(
      t,
      phones.values.first,
      BodyPage(now: () => now),
      profile: weighed,
    );
    // The two boxes on top are gone; both averages are drawn and read out.
    expect(find.text('Média do mês'), findsNothing);
    expect(find.text('IMC médio'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('média 59,3 kg')), findsOneWidget);
    expect(find.textContaining('média 20,5'), findsOneWidget);
    // Weight alone (no waist): no BMI, a line asks for the waist.
    await overflow(
      t,
      phones.values.first,
      BodyPage(now: () => now),
      profile: weighed.copyWith(measures: const []),
    );
    expect(find.textContaining('média 20,5'), findsNothing);
    expect(find.textContaining('medir a cintura'), findsOneWidget);
    // Order: chart, BMI, measures (the weigh-ins are in the history; the
    // reminders moved to the ⚙️ beside the title).
    // A tall screen shows the whole page, so the order reads top to bottom.
    await overflow(
      t,
      (const Size(411, 2200), 30.0, 48.0),
      BodyPage(now: () => now),
      profile: weighed,
    );
    final tops = [
      for (final f in [
        find.bySemanticsLabel(RegExp('média 59,3')),
        find.textContaining('média 20,5'),
        find.text('Medidas'),
      ])
        t.getTopLeft(f.first).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.text('Lembrete semanal'), findsNothing);
    expect(find.byTooltip('Ajustes desta tela'), findsWidgets);
    expect(find.text('59,6 kg'), findsNothing);
    // "Registrar peso" is the small "+" in the weight card, read out.
    expect(find.text('Registrar peso'), findsNothing);
    expect(find.byTooltip('Registrar peso'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('objetivo: "Escolher" pequeno no card, sem botão grande', (
    t,
  ) async {
    still(t);
    final daily = DailySummaryController(
      repository: FakeNutrition(),
      accountId: 'a',
      currentAccountId: () => 'a',
    );
    addTearDown(daily.dispose);
    await daily.load();
    final extra = await overflow(
      t,
      phones.values.first,
      tab(
        DailyOverview(
          controller: daily,
          name: 'Pessoa',
          food: true,
          openNutrition: () {},
          openCatalog: () {},
          openActivity: () {},
        ),
      ),
    );
    expect(extra, 0);
    expect(find.textContaining('Escolher Ganhar'), findsNothing);
    // Read out with the goal's name; choosing leaves the picker.
    expect(find.bySemanticsLabel('Escolher Ganhar massa'), findsOneWidget);
    await t.tap(find.text('Escolher'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Escolher'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
