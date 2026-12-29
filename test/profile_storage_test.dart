import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/features/auth/presentation/auth_controller.dart';
import 'package:trainforge/features/onboarding/onboarding_page.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/l10n/generated/app_localizations.dart';
import 'package:trainforge/shared/widgets/auth_gate.dart';

import 'auth_controller_test.dart' show SessionFixture, fixtureProfile;
import 'nutrition_test.dart' show FakeNutrition;

class _Vault extends MemoryOnboardingStore {
  bool failRead = false, failWrite = false;
  int writes = 0;
  _Vault(super.values);
  @override
  Future<OnboardingProfile?> read(String accountId) =>
      failRead ? Future.error(StateError('vault')) : super.read(accountId);
  @override
  Future<void> write(String accountId, OnboardingProfile? profile) async {
    if (failWrite) throw StateError('vault');
    writes++;
    await super.write(accountId, profile);
  }
}

void main() {
  test('damaged answers are an error, not a first use', () async {
    FlutterSecureStorage.setMockInitialValues({
      'trainforge.onboarding.v1.a': '{"weightKg":7',
    });
    final c = OnboardingController(store: SecureOnboardingStore());
    await c.load('a');
    expect(c.unreadable('a'), isTrue);
    expect(c.loaded('a'), isFalse);
  });

  test('a failed save is known and clears once it works', () async {
    final vault = _Vault({})..failWrite = true;
    final c = OnboardingController(store: vault);
    await c.save('a', const OnboardingProfile(weightKg: 70));
    expect(c.unsaved('a'), isTrue);
    vault.failWrite = false;
    await c.save('a', const OnboardingProfile(weightKg: 71));
    expect(c.unsaved('a'), isFalse);
    expect(vault.values['a']!.weightKg, 71);
  });

  testWidgets('an unreadable profile never asks the first questions', (
    t,
  ) async {
    final vault = _Vault({
      fixtureProfile.id: OnboardingProfile(
        weightKg: 70,
        completedAt: DateTime(2026),
      ),
    })..failRead = true;
    final auth = AuthController(SessionFixture()..profile = fixtureProfile);
    addTearDown(auth.dispose);
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: AuthGate(
          controller: auth,
          nutritionRepository: FakeNutrition(),
          onboarding: OnboardingController(store: vault),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Não consegui abrir suas respostas'), findsOneWidget);
    expect(find.byType(OnboardingPage), findsNothing);
    expect(vault.writes, 0);
    vault.failRead = false;
    await t.tap(find.text('Tentar novamente'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Não consegui abrir suas respostas'), findsNothing);
    expect(vault.values[fixtureProfile.id]!.weightKg, 70);
  });
}
