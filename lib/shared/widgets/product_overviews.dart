import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/core/l10n/localized_context.dart';
import 'package:trainforge/shared/widgets/ui_scale.dart';
import 'package:trainforge/features/home/presentation/pages/today_page.dart';
import 'package:flutter/foundation.dart';
import 'package:trainforge/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:trainforge/features/body/presentation/body_views.dart';
import 'package:trainforge/features/nutrition/presentation/daily_summary_controller.dart';
import 'figma_bottom_nav.dart';
import 'figma_components.dart';
import 'package:trainforge/features/activity/presentation/evolution_source.dart';
import 'package:trainforge/features/nutrition/presentation/food_board.dart';
import 'package:trainforge/features/nutrition/domain/nutrition.dart';
import 'shell_labels.dart';
import 'package:trainforge/features/activity/domain/activity_repository.dart';
import 'package:trainforge/features/activity/presentation/activity_page.dart';
import 'package:trainforge/features/food_reference/domain/food_reference.dart';
import 'package:trainforge/features/history/domain/month_history.dart';
import 'package:trainforge/features/history/presentation/history_page.dart';

const tfBlue = Color(0xffc9eaf7), tfYellow = Color(0xfff8eba5);

class DailyOverview extends StatelessWidget {
  final DailySummaryController controller;
  final String name;
  final bool food;
  final ValueChanged<DateTime>? openDay;
  final VoidCallback openNutrition, openCatalog, openActivity;

  /// Voice and photo entry, only when this build can do them.
  final VoidCallback? openVoice, openPhoto;

  /// "Monte o prato", when the diary can record meals.
  final Future<void> Function({
    String? title,
    List<FoodReference> foods,
    Map<String, String> quantities,
  })?
  openPlate;

  /// The offline diary (water and today's meals), when available.
  final NutritionRepository? diary;

  /// The "+" menu's "Refeição" (food tab only).
  final ValueListenable<int>? mealShortcut;
  const DailyOverview({
    super.key,
    required this.controller,
    required this.name,
    required this.food,
    this.openDay,
    required this.openNutrition,
    required this.openCatalog,
    required this.openActivity,
    this.openVoice,
    this.openPhoto,
    this.openPlate,
    this.diary,
    this.mealShortcut,
  });
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (!food) {
        return TodayPage(
          controller: controller,
          // The name the person asked to be called, when given.
          name: OnboardingScope.maybeOf(context)?.profile?.nickname ?? name,
          openNutrition: openNutrition,
          openCatalog: openCatalog,
          openActivity: openActivity,
          openDay: openDay,
        );
      }
      final state = controller.loading
          ? context.l10n.loadingQuery
          : controller.failed
          ? context.l10n.queryUnavailable
          : context.l10n.sourceSubtotals;
      return RefreshIndicator(
        // The spinner appears below the floating header.
        edgeOffset: FloatingHeaderInset.of(context),
        onRefresh: controller.load,
        child: FigmaContent(
          // Short title, like Evolução, so the page fits one screen.
          title: TrainForgeDestination.food.localizedLabel(context),
          // No date line: the page fits one screen (the day is today).
          subtitle: '',
          onHistory: diary == null
              ? null
              : () => openHistory(
                  context,
                  tab: HistoryTab.energy,
                  nutrition: diary,
                  openDay: openDay,
                ),
          children: [
            // Only the first read shows progress: a reload after a tap
            // keeps the board in place (no jump or flash).
            if (controller.loading && controller.summary == null)
              SkeletonPage(
                label: context.l10n.loadingDayRecords,
                cards: 2,
                title: false,
              ),
            if (controller.failed) ...[
              Text(state),
              OutlinedButton(
                onPressed: controller.load,
                child: Text(context.l10n.updateDayRecords),
              ),
            ],
            FoodBoard(
              controller: controller,
              diary: diary,
              openNutrition: openNutrition,
              openVoice: openVoice,
              openPhoto: openPhoto,
              openPlate: openPlate,
              mealShortcut: mealShortcut,
            ),
          ],
        ),
      );
    },
  );
}

/// Evolução tab: workout sessions history (the former Atividade tab) plus
/// the food diary. With nothing recorded, one friendly line and one button.
class EvolutionPage extends StatelessWidget {
  final ActivityRepository? activity;
  final NutritionRepository? nutrition;
  final String accountId;
  final String? Function() currentAccountId;
  final Listenable sessionChanges;
  final VoidCallback openNutrition, openWorkouts;

  /// Opens a day of the food diary (from the history).
  final void Function(DateTime day)? openDay;
  const EvolutionPage({
    super.key,
    required this.activity,
    required this.accountId,
    required this.currentAccountId,
    required this.sessionChanges,
    required this.openNutrition,
    required this.openWorkouts,
    this.nutrition,
    this.openDay,
  });

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    // Short phones skip the intro line so the board fits one screen.
    final intro = context.uiCompact ? '' : l('evolutionIntro');
    // The dashboard on top, fed by real records; while there are none, its
    // cards preview how they fill and one button starts the first workout.
    Widget board(List<ActivityDetail> sessions) => EvolutionBoard(
      sessions: sessions,
      nutrition: nutrition,
      openDay: openDay,
      body: const BodyCard(),
    );
    final repository = activity;
    if (repository == null) {
      return FigmaContent(
        title: l('evolutionTitle'),
        subtitle: intro,
        onHistory: () => openHistory(
          context,
          tab: HistoryTab.workouts,
          nutrition: nutrition,
          openDay: openDay,
        ),
        children: [board(const [])],
      );
    }
    return ActivityPage(
      repository: repository,
      accountId: accountId,
      currentAccountId: currentAccountId,
      sessionChanges: sessionChanges,
      title: l('evolutionTitle'),
      intro: intro,
      header: (feed) => board(feed.sessions),
      onHistory: (feed) => openHistory(
        context,
        tab: HistoryTab.workouts,
        nutrition: nutrition,
        sessions: feed?.sessions ?? const [],
        openDay: openDay,
      ),
      // Nothing else while the history is empty: the board says it all.
      empty: const SizedBox.shrink(),
    );
  }
}
