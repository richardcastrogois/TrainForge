import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/auth/domain/auth_profile.dart';
import 'package:trainforge/features/auth/presentation/auth_controller.dart';
import 'package:trainforge/features/auth/presentation/pages/auth_page.dart';
import 'package:trainforge/features/auth/presentation/pages/guest_page.dart';
import 'package:trainforge/features/body/domain/body.dart';
import 'package:trainforge/features/body/domain/measures.dart';
import 'package:trainforge/features/body/presentation/body_views.dart';
import 'package:trainforge/features/catalog/presentation/catalog_controller.dart';
import 'package:trainforge/features/food_reference/data/catalog_installer.dart';
import 'package:trainforge/features/food_reference/data/local_food_repository.dart';
import 'package:trainforge/features/food_reference/presentation/catalog_tools_page.dart';
import 'package:trainforge/features/food_reference/presentation/food_controller.dart';
import 'package:trainforge/features/food_reference/presentation/food_page.dart';
import 'package:trainforge/features/history/domain/month_history.dart';
import 'package:trainforge/features/history/presentation/history_page.dart';
import 'package:trainforge/features/legal/legal_controller.dart';
import 'package:trainforge/features/legal/presentation/legal_pages.dart';
import 'package:trainforge/features/nutrition/data/nutrition_local_store.dart';
import 'package:trainforge/features/nutrition/data/offline_nutrition_repository.dart';
import 'package:trainforge/features/nutrition/domain/food_goals.dart';
import 'package:trainforge/features/nutrition/domain/guia_meals.dart';
import 'package:trainforge/features/nutrition/domain/nutrition.dart';
import 'package:trainforge/features/nutrition/presentation/energy_views.dart';
import 'package:trainforge/features/nutrition/presentation/meal_draft_page.dart';
import 'package:trainforge/features/nutrition/presentation/swap_food_page.dart';
import 'package:trainforge/features/nutrition/presentation/meals_today_page.dart';
import 'package:trainforge/features/onboarding/about_you_page.dart';
import 'package:trainforge/features/onboarding/onboarding_page.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/features/privacy/presentation/delete_account_page.dart';
import 'package:trainforge/features/privacy/presentation/privacy_controller.dart';
import 'package:trainforge/features/privacy/presentation/privacy_page.dart';
import 'package:trainforge/features/training_library/data/training_library.dart';
import 'package:trainforge/features/training_library/data/workout_log.dart';
import 'package:trainforge/features/training_library/presentation/training_library_page.dart';
import 'package:trainforge/features/training_library/presentation/training_session_page.dart';
import 'package:trainforge/l10n/generated/app_localizations.dart';
import 'package:trainforge/shared/widgets/account_page.dart';
import 'package:trainforge/shared/widgets/figma_bottom_nav.dart';
import 'package:trainforge/shared/widgets/product_shell.dart';

import 'auth_controller_test.dart' show SessionFixture;
import 'catalog_test.dart' show FixtureCatalog;
import 'privacy_test.dart' show FixturePrivacy;
import 'support/svg_scene.dart';

/// Writes the current screens as layered SVG for the Figma file, with made-up
/// data, when TF_FIGMA_OUT (folder) and TF_FIGMA_CATALOG (the unpacked
/// catalog.sqlite) are given with --dart-define.
/// Skipped in normal runs; docs/design/README.md has the whole path.
void main() {
  const out = String.fromEnvironment('TF_FIGMA_OUT');
  const catalog = String.fromEnvironment('TF_FIGMA_CATALOG');
  const account = '11111111-1111-4111-8111-111111111111';
  final today = DateTime.now();
  DateTime at(int days, [int h = 8, int m = 0]) =>
      DateTime(today.year, today.month, today.day - days, h, m);

  testWidgets('screens for Figma', skip: out.isEmpty, (t) async {
    sqfliteFfiInit();
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(top: 30, bottom: 24);
    t.view.viewPadding = const FakeViewPadding(top: 30, bottom: 24);
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);

    late Database foods;
    final diary = (await t.runAsync(() async {
      final inter = FontLoader('Inter')
        ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/Inter-Bold.ttf'));
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await inter.load();
      await icons.load();
      foods = await databaseFactoryFfi.openDatabase(
        catalog,
        options: OpenDatabaseOptions(readOnly: true),
      );
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          singleInstance: false,
          onCreate: (db, _) => NutritionLocalStore.createSchema(db),
        ),
      );
      final repository = OfflineNutritionRepository(
        store: NutritionLocalStore(
          accountId: account,
          currentAccountId: () => account,
          databaseOpener: () async => db,
        ),
        autoSync: false,
        catalog: LocalFoodRepository(() async => foods),
      );
      Future<void> eat(DateTime when, Map<String, String> plate) async {
        for (final MapEntry(:key, :value) in plate.entries) {
          final page = await repository.catalog.list(q: key);
          final food = page.items.firstWhere(
            (f) => f.name.startsWith(key.split(' ').first),
            orElse: () => page.items.first,
          );
          await repository.saveEntry({
            'foodId': food.id,
            'foodVersion': food.versionId,
            'quantity': value,
            'unit': 'g',
            'preparation': '',
            'occurredAt': when.toUtc().toIso8601String(),
            'timezone': offsetZone(when),
            'quantityEvidence': 'estimated',
            'revision': 0,
          }, mutationKey());
        }
      }

      for (final day in [0, 1, 2, 4]) {
        await eat(at(day, 7, 40), {
          'Pão, trigo, francês': '50',
          'Mamão, papaia, cru': '120',
        });
        await eat(at(day, 12, 20), {
          'Arroz, tipo 1, cozido': '150',
          'Feijão, carioca, cozido': '100',
          'Frango, peito, sem pele, grelhado': '100',
        });
      }
      return repository;
    }))!;

    final onboarding = OnboardingController(store: MemoryOnboardingStore());
    final legal = _Allowed();
    const person = AuthProfile(
      id: 'figma',
      name: 'Ana Souza',
      email: 'ana@exemplo.com.br',
    );
    final auth = AuthController(SessionFixture())..profile = person;
    final id = person.id;
    await onboarding.save(
      id,
      OnboardingProfile(
        places: const {'casa'},
        confidence: 'iniciante',
        completedAt: DateTime.utc(2026, 11, 25),
        bodyReference: 'female',
        heightCm: 165,
        weightKg: 63,
        birthYear: today.year - 34,
        activity: 'lowActive',
        foodGoal: 'saude',
        weighIns: [
          for (final (d, kg) in [(24, 64.2), (17, 63.8), (10, 63.1), (2, 62.7)])
            WeighIn(at(d), kg),
        ],
        measures: [
          Measurement(at(20), {MeasureSite.waist: 76, MeasureSite.hip: 99}),
          Measurement(at(2), {MeasureSite.waist: 74.5, MeasureSite.hip: 98}),
        ],
      ),
    );
    final plans = CatalogController(FixtureCatalog());
    addTearDown(() {
      auth.dispose();
      plans.dispose();
      diary.dispose();
    });

    final workouts = WorkoutLog(diary.store);
    addTearDown(workouts.dispose);
    await t.runAsync(() async {
      for (final (n, day, name, minutes) in [
        (1, 1, 'Treino em casa', 20),
        (2, 3, 'Caminhada no parque', 30),
        (3, 5, 'Treino em casa', 18),
      ]) {
        await workouts.finish(
          WorkoutRecord(
            id: 'w$n',
            sessionId: 's',
            name: name,
            at: at(day, 18),
            minutes: minutes,
            effort: WorkoutEffort.good,
            done: const {},
            exercises: 6,
          ),
        );
      }
    });
    final key = GlobalKey();
    Future<void> show(Widget page) async {
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: WorkoutScope(
            log: workouts,
            child: LegalScope(
              controller: legal,
              child: OnboardingScope(
                controller: onboarding,
                accountId: id,
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  locale: const Locale('pt', 'BR'),
                  supportedLocales: AppLocalizations.supportedLocales,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  theme: TrainForgeTheme.light,
                  home: page,
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Databases and images answer outside the test's clock.
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await t.pump(const Duration(milliseconds: 250));
      }
    }

    final written = <String>[];
    Future<void> capture(String name) async {
      await settle();
      final failure = t.takeException();
      if (failure != null) {
        debugPrint('$name: ${'$failure'.split('\n').first}');
      }
      final box = key.currentContext!.findRenderObject()! as RenderBox;
      final scene = SvgScene();
      var svg = scene.render(
        box,
        SvgScene.assetsUnder(key.currentContext! as Element),
      );
      await t.runAsync(() async {
        for (final (image, src, dst, n) in scene.images) {
          final w = (dst.width * 3).clamp(2, 780).round();
          final h = (dst.height * 3).clamp(2, 1688).round();
          final recorder = ui.PictureRecorder();
          Canvas(recorder).drawImageRect(
            image,
            src,
            Offset.zero & Size(w.toDouble(), h.toDouble()),
            Paint()..filterQuality = FilterQuality.medium,
          );
          final small = await recorder.endRecording().toImage(w, h);
          final png = await small.toByteData(format: ui.ImageByteFormat.png);
          svg = svg.replaceFirst(
            '@IMAGE$n@',
            'data:image/png;base64,${base64Encode(png!.buffer.asUint8List())}',
          );
        }
        await File('$out/$name.svg').writeAsString(svg);
        final shot = await (box as RenderRepaintBoundary).toImage();
        final png = await shot.toByteData(format: ui.ImageByteFormat.png);
        await File('$out/$name.png').writeAsBytes(png!.buffer.asUint8List());
      });
      written.add(name);
    }

    await show(AuthPage(controller: AuthController(SessionFixture())));
    await capture('01 Entrada');
    await show(GuestPage(controller: AuthController(SessionFixture())));
    await capture('02 Conheça o app');
    await show(LegalConsentPage(controller: legal, accountId: id));
    await capture('03 Termos e privacidade');
    await show(HealthConsentPage(controller: legal, accountId: id));
    await capture('04 Dados de saúde');
    await show(OnboardingPage(askBody: true, onDone: (_) {}));
    await capture('05 Primeiras perguntas');

    await show(
      ProductShell(
        controller: auth,
        plansController: plans,
        nutritionRepository: diary,
      ),
    );
    await capture('10 Hoje');
    for (final (n, destination) in [
      ('11 Treinos', TrainForgeDestination.workouts),
      ('12 Alimentação', TrainForgeDestination.food),
      ('13 Evolução', TrainForgeDestination.evolution),
    ]) {
      await t.tap(find.byTooltip(destination.label).first);
      await capture(n);
    }

    await show(
      MealsTodayPage(
        goal: FoodGoal.eatBetter,
        diary: diary,
        now: DateTime.now,
        openPlate: null,
        openDiary: () {},
      ),
    );
    await capture('20 Refeições de hoje');
    await show(
      MealChoicePage(goal: FoodGoal.eatBetter, diary: diary, now: DateTime.now),
    );
    await capture('19 O que você vai registrar');
    await show(
      MealDraftPage(
        repository: diary,
        nutrition: diary,
        accountId: id,
        currentAccountId: () => id,
        sessionChanges: auth,
        initialTitle: 'Almoço',
        kind: 'lunch',
        suggest: true,
      ),
    );
    await capture('21 O prato');
    await show(
      SwapFoodPage(
        group: GuiaGroup.beans,
        current: 'Feijão, carioca, cozido',
        repository: diary.catalog,
      ),
    );
    await capture('22 Trocar alimento');
    await show(const EnergyPage());
    await capture('23 Energia do dia');
    final search = FoodController(
      LocalFoodRepository(
        () async => foods,
        labels: () => rootBundle.loadString('assets/food_catalog/labels.json'),
      ),
    );
    addTearDown(search.dispose);
    await show(FoodPage(controller: search, selectForConsumption: true));
    await t.tap(find.text('Vegano'));
    await capture('24 Buscar alimento');
    await show(CatalogToolsPage(installer: _Kitchens()));
    await capture('25 Cozinhas do mundo');
    await show(const BodyPage());
    await capture('30 Corpo');
    await show(HistoryPage(initial: HistoryTab.weight, nutrition: diary));
    await capture('31 Histórico do peso');
    await show(const TrainingLibraryPage());
    await capture('40 Biblioteca de treinos');
    final library = (await t.runAsync(
      () => TrainingLibrary.load(
        () => rootBundle.loadString(TrainingLibrary.asset),
      ),
    ))!;
    await show(
      TrainingSessionPage(session: library.forCell('casa-iniciante').first),
    );
    await capture('41 Treino');
    await show(AccountPage(controller: auth));
    await capture('50 Conta');
    final privacy = PrivacyController(
      FixturePrivacy(),
      currentAccountId: () => id,
    );
    addTearDown(privacy.dispose);
    await show(
      PrivacyPage(
        authenticated: true,
        controller: privacy,
        currentAccountId: () => id,
      ),
    );
    await capture('53 Meus dados');
    await show(
      DeleteAccountPage(
        controller: privacy,
        accountId: id,
        currentAccountId: () => id,
        reauthenticate: () async {},
      ),
    );
    await capture('54 Apagar minha conta');
    await show(LegalSettingsPage(controller: legal, accountId: id));
    await capture('51 Termos e consentimento');
    await show(const AboutYouPage());
    await capture('52 Sobre você');
    debugPrint('written: ${written.length}');
    await t.pumpWidget(const SizedBox());
    await t.runAsync(foods.close);
  });
}

class _Db extends Fake implements Database {}

/// Brazil and one kitchen installed; nothing is downloaded.
class _Kitchens extends CatalogInstaller {
  @override
  Future<Map<String, dynamic>> manifest() async => {};
  @override
  Future<List<FoodCollectionDatabase>> collections() async => [
    FoodCollectionDatabase('italian', _Db()),
  ];
}

/// Health data allowed; nothing is saved or sent.
class _Allowed extends LegalController {
  @override
  bool? healthGranted(String accountId) => true;
}
