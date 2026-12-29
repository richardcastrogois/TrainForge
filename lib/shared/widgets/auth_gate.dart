import 'package:trainforge/shared/widgets/shell_labels.dart';
import 'package:trainforge/shared/widgets/app_opening.dart';
import 'package:trainforge/shared/widgets/shader_warmup.dart';
import 'package:trainforge/core/log/perf_trace.dart';
import 'package:trainforge/core/l10n/localized_context.dart';
import 'startup_page.dart';
import 'package:trainforge/features/nutrition/domain/nutrition.dart';
import 'package:flutter/material.dart';
import 'package:trainforge/composition/app_dependency_scope.dart';
import 'package:trainforge/features/auth/presentation/auth_controller.dart';
import 'package:trainforge/features/auth/presentation/pages/auth_page.dart';
import 'product_shell.dart';
import 'package:trainforge/features/legal/legal_controller.dart';
import 'package:trainforge/features/legal/presentation/legal_pages.dart';
import 'package:trainforge/features/privacy/data/device_data.dart';
import 'package:trainforge/features/onboarding/onboarding_page.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';

class AuthGate extends StatefulWidget {
  final AuthController? controller;
  final NutritionRepository? nutritionRepository;
  final LegalController? legal;
  final OnboardingController? onboarding;
  const AuthGate({
    super.key,
    this.controller,
    this.nutritionRepository,
    this.legal,
    this.onboarding,
  });
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final AuthController controller;
  late final LegalController legal = widget.legal ?? LegalController();
  late final OnboardingController onboarding =
      widget.onboarding ?? OnboardingController();
  String? accountId;
  @override
  void initState() {
    super.initState();
    controller =
        widget.controller ??
        AuthController(
          AppDependencyScope.read(context).createSessionRepository(),
        );
    accountId = controller.profile?.id;
    controller.addListener(accountChanged);
    onboarding.addListener(saveChecked);
    perfMark('auth:restore');
    // Then, an erasure the app was closed in the middle of, if there is one.
    controller.restore().whenComplete(resumeErasures).ignore();
  }

  bool _unsaved = false;

  /// Says once when a change of the profile could not be kept on the phone.
  void saveChecked() {
    final id = accountId;
    final unsaved = id != null && onboarding.unsaved(id);
    if (unsaved == _unsaved) return;
    _unsaved = unsaved;
    if (!unsaved || !mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(shellLabel(context, 'profileUnsaved'))),
    );
  }

  void accountChanged() {
    final next = controller.profile?.id;
    if (next == accountId) return;
    final previous = accountId;
    accountId = next;
    if (previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
      });
    }
  }

  @override
  void dispose() {
    controller.removeListener(accountChanged);
    onboarding.removeListener(saveChecked);
    if (widget.controller == null) controller.dispose();
    if (widget.legal == null) legal.dispose();
    if (widget.onboarding == null) onboarding.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([controller, legal, onboarding]),
    builder: (context, _) {
      final profile = controller.profile;
      // Only session restoration covers the screen; sign-in keeps the entry visible.
      if (controller.restoring && profile == null) {
        return ShaderWarmup(
          child: StartupPage(label: context.l10n.restoringSession),
        );
      }
      if (profile == null) {
        // No fade: the entry continues the splash on the same green canvas.
        return LegalScope(
          controller: legal,
          child: AuthPage(
            key: const ValueKey('signed-out'),
            controller: controller,
          ),
        );
      }
      // Terms, Privacy and health consent belong to the account: visitors keep
      // everything on the device and never reach this gate.
      if (!legal.accountLoaded(profile.id)) {
        final id = profile.id;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) legal.loadAccount(id);
        });
        return ShaderWarmup(
          child: StartupPage(label: context.l10n.restoringSession),
        );
      }
      if (legal.needsTerms(profile.id)) {
        return LegalConsentPage(
          key: ValueKey('legal-${profile.id}'),
          controller: legal,
          accountId: profile.id,
          onDeleteAccount: controller.logout,
        );
      }
      if (legal.healthGranted(profile.id) == null) {
        return HealthConsentPage(
          key: ValueKey('health-${profile.id}'),
          controller: legal,
          accountId: profile.id,
        );
      }
      if (onboarding.unreadable(profile.id)) {
        return _UnreadableProfile(
          retry: () => onboarding.load(profile.id),
          startOver: () => onboarding.startOver(profile.id),
        );
      }
      // First questions: once per account on this device, all optional.
      if (!onboarding.loaded(profile.id)) {
        final id = profile.id;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) onboarding.load(id);
        });
        return ShaderWarmup(
          child: StartupPage(label: context.l10n.restoringSession),
        );
      }
      if (onboarding.profile(profile.id)?.completed != true) {
        // The first questions also warm up the main screen's effects, so
        // it does not open blank right after installing.
        return ShaderWarmup(
          child: OnboardingPage(
            key: ValueKey('onboarding-${profile.id}'),
            initial: onboarding.profile(profile.id),
            askBody: legal.healthGranted(profile.id) == true,
            onDone: (answers) => onboarding.save(profile.id, answers),
          ),
        );
      }
      return LegalScope(
        controller: legal,
        child: OnboardingScope(
          controller: onboarding,
          accountId: profile.id,
          // No fade-in: its first frame (opacity 0) is also the main
          // screen's slow first frame after installing (about 2 s on a
          // Galaxy A34), which showed as a blank screen. Without it the
          // previous screen stays until the content is drawn.
          child: AppOpening(
            label: shellLabel(context, 'openingPreparing'),
            child: ProductShell(
              key: ValueKey(profile.id),
              controller: controller,
              nutritionRepository: widget.nutritionRepository,
            ),
          ),
        ),
      );
    },
  );
}

/// The answers exist but the phone could not read them. Never shown as a
/// first use: answering again would write over weigh-ins and measurements.
class _UnreadableProfile extends StatelessWidget {
  final VoidCallback retry, startOver;
  const _UnreadableProfile({required this.retry, required this.startOver});
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Text(
                  l('profileUnreadable'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(l('profileUnreadableBody'), textAlign: TextAlign.center),
                FilledButton(onPressed: retry, child: Text(context.l10n.retry)),
                TextButton(
                  onPressed: startOver,
                  child: Text(l('profileStartOver')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
