import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/auth/domain/auth_profile.dart';
import 'package:trainforge/features/auth/presentation/auth_controller.dart';
import 'package:trainforge/features/catalog/presentation/catalog_controller.dart';
import 'package:trainforge/features/food_reference/data/local_food_repository.dart';
import 'package:trainforge/features/legal/legal_controller.dart';
import 'package:trainforge/features/nutrition/data/nutrition_local_store.dart';
import 'package:trainforge/features/nutrition/data/offline_nutrition_repository.dart';
import 'package:trainforge/features/nutrition/domain/nutrition.dart';
import 'package:trainforge/features/nutrition/presentation/meals_today_page.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/l10n/generated/app_localizations.dart';
import 'package:trainforge/shared/widgets/figma_bottom_nav.dart';
import 'package:trainforge/shared/widgets/product_shell.dart';
import 'auth_controller_test.dart' show SessionFixture;
import 'catalog_test.dart' show FixtureCatalog;

const _account = '66666666-6666-4666-8666-666666666666';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await t.pump(const Duration(milliseconds: 300));
  }
}

/// The whole way with the real local diary: "Buscar" on the food tab, which
/// meal, the food, its grams, "Salvar", and next time the same meal ready.
void main() {
  sqfliteFfiInit();

  testWidgets('one way to record: meal, food, grams, save, repeat', (t) async {
    t.view.physicalSize = const Size(420, 1900);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    late Database db;
    late OfflineNutritionRepository diary;
    await t.runAsync(() async {
      db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          singleInstance: false,
          onCreate: (db, _) => NutritionLocalStore.createSchema(db),
        ),
      );
      diary = OfflineNutritionRepository(
        store: NutritionLocalStore(
          accountId: _account,
          currentAccountId: () => _account,
          databaseOpener: () async => db,
        ),
        autoSync: false,
        catalog: LocalFoodRepository(() async => throw StateError('none')),
      );
      await diary.createFood({
        'name': 'Marmita da casa',
        'preparation': '',
        'basis': {'quantity': '100', 'unit': 'g'},
        'nutrients': [
          {'name': 'Energia', 'unit': 'kcal', 'value': '120'},
        ],
      }, mutationKey());
    });
    final auth = AuthController(SessionFixture())
      ..profile = const AuthProfile(id: _account, name: 'Ana', email: '');
    final plans = CatalogController(FixtureCatalog());
    final onboarding = OnboardingController(store: MemoryOnboardingStore());
    await onboarding.save(
      _account,
      const OnboardingProfile(foodGoal: 'saude', bodyReference: 'female'),
    );
    addTearDown(() {
      auth.dispose();
      plans.dispose();
    });
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: TrainForgeTheme.light,
        home: LegalScope(
          controller: LegalController(),
          child: OnboardingScope(
            controller: onboarding,
            accountId: _account,
            child: ProductShell(
              controller: auth,
              plansController: plans,
              nutritionRepository: diary,
            ),
          ),
        ),
      ),
    );
    await _settle(t);
    await t.tap(find.byTooltip(TrainForgeDestination.food.label).first);
    await _settle(t);

    Future<void> openLunch() async {
      await t.tap(find.text('Buscar').first);
      await _settle(t);
      expect(find.byType(MealChoicePage), findsOneWidget);
      await t.tap(find.text('Almoço'));
      await _settle(t);
    }

    await openLunch();
    // "Buscar" goes straight to choosing the food on the lunch plate.
    await t.tap(
      find.text(lookupAppLocalizations(const Locale('pt', 'BR')).mealOwnFoods),
    );
    await _settle(t);
    await t.tap(find.text('Marmita da casa').first);
    await _settle(t);
    await t.enterText(find.byKey(const Key('amount-field')), '350');
    await _settle(t);
    await t.ensureVisible(find.text('Pronto'));
    await t.tap(find.text('Pronto'));
    await _settle(t);
    expect(find.text('420'), findsOneWidget); // 350 g × 1,2
    await t.tap(find.text('Salvar almoço'));
    await _settle(t);
    final saved = (await t.runAsync(() => diary.store.resources('meal')))!;
    expect(object(saved.single['meal'])['title'], 'Almoço');
    expect(objects(saved.single['entries']).single['quantity'], '350');

    // Next time: the same lunch is one tap away.
    await openLunch();
    await t.tapAt(const Offset(200, 20)); // closes "where is the food"
    await _settle(t);
    await t.tap(find.textContaining('última vez: hoje'));
    await _settle(t);
    expect(find.text('350 g'), findsOneWidget);
    expect(find.text('420'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() async {
      diary.dispose();
      await db.close();
    });
  });
}
