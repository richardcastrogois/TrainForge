import 'package:flutter/material.dart';
import 'package:trainforge/features/legal/legal_controller.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';

/// The profile (OnboardingScope) and consent (LegalScope) live under the
/// first route, so a pushed page does not see them by itself. Every page
/// that reads the profile is pushed through here.
Widget withProfileScopes(BuildContext context, Widget page) {
  final scope = OnboardingScope.maybeOf(context);
  final legal = LegalScope.maybeOf(context);
  var child = page;
  if (scope != null) {
    child = OnboardingScope(
      controller: scope.notifier!,
      accountId: scope.accountId,
      child: child,
    );
  }
  if (legal != null) child = LegalScope(controller: legal, child: child);
  return child;
}

/// Pushes [page] keeping the profile and consent scopes.
Future<T?> pushWithProfile<T>(BuildContext context, Widget page) =>
    Navigator.push<T>(
      context,
      MaterialPageRoute(builder: (_) => withProfileScopes(context, page)),
    );
