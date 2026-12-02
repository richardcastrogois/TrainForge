import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/body/presentation/body_views.dart';
import 'package:trainforge/features/nutrition/domain/energy.dart';
import 'package:trainforge/features/onboarding/body_reference_sheet.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/shared/widgets/info_note.dart';
import 'package:trainforge/shared/widgets/scoped_route.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';

/// The weight used in the equation: the last weigh-in, else the first
/// answer.
double? currentWeight(OnboardingProfile? p) {
  if (p == null) return null;
  if (p.weighIns.isNotEmpty) return p.weighIns.last.kg;
  return p.weightKg?.toDouble();
}

/// The day's energy for the person on screen, or null while something is
/// missing (see [missingForEnergy]).
DayEnergy? energyOf(OnboardingProfile? p, DateTime now) => dayEnergy(
  body: p?.bodyReference,
  age: ageFrom(p?.birthYear, now),
  heightCm: p?.heightCm,
  weightKg: currentWeight(p),
  activity: p?.activity,
);

/// Label keys of what the equation still needs, in asking order.
List<String> missingForEnergy(OnboardingProfile? p) => [
  if (p?.bodyReference == null) 'energyNeedTable',
  if (p?.heightCm == null) 'energyNeedHeight',
  if (currentWeight(p) == null) 'energyNeedWeight',
  if (p?.birthYear == null) 'energyNeedYear',
  if (p?.activity == null) 'energyNeedActivity',
];

String _kcal(BuildContext context, int v) => NumberFormat.decimalPattern(
  Localizations.localeOf(context).toLanguageTag(),
).format(v);

/// "Cerca de 320–430 kcal" for one meal, or null without the day's energy.
String? mealEstimate(BuildContext context, String kind, DayEnergy? day) {
  if (day == null) return null;
  final (lo, hi) = mealRange(kind, day.kcal);
  return shellLabel(
    context,
    'mealEstimate',
  ).replaceAll('{a}', _kcal(context, lo)).replaceAll('{b}', _kcal(context, hi));
}

/// "Energia do dia" at the top of today's meals: the number with its
/// margin and source, or an invitation to answer what is missing. Only
/// with the health-data consent.
class EnergyCard extends StatelessWidget {
  final DateTime Function() now;
  const EnergyCard({super.key, this.now = DateTime.now});

  @override
  Widget build(BuildContext context) {
    if (!bodyAllowed(context)) return const SizedBox.shrink();
    String l(String k) => shellLabel(context, k);
    final p = OnboardingScope.maybeOf(context)?.profile;
    final day = energyOf(p, now());
    final age = ageFrom(p?.birthYear, now());
    final young = age != null && age < adultAge;
    return Material(
      color: context.tf.surface,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showEnergySheet(context),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '⚡ ${l(day == null ? 'energyAsk' : 'energyTitle')}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: context.tf.primary),
                ],
              ),
              if (day != null) ...[
                Text(
                  l('energyValue').replaceAll('{k}', _kcal(context, day.kcal)),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: context.tf.primary,
                  ),
                ),
                Text(
                  l('energyMargin').replaceAll('{e}', '${day.error}'),
                  style: TextStyle(fontSize: 12, color: context.tf.muted),
                ),
              ] else
                Text(
                  young
                      ? l('energyUnder19')
                      : '${l('energyAskHint')} ${l('energyMissing').replaceAll('{x}', missingForEnergy(p).map(l).join(', '))}',
                  style: TextStyle(fontSize: 12.5, color: context.tf.muted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks the birth year and the activity level (and points to the body
/// table, height and weight when missing), with the sources.
Future<void> showEnergySheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => withProfileScopes(context, const _EnergySheet()),
    );

class _EnergySheet extends StatefulWidget {
  const _EnergySheet();
  @override
  State<_EnergySheet> createState() => _EnergySheetState();
}

class _EnergySheetState extends State<_EnergySheet> {
  late final OnboardingProfile? start = OnboardingScope.maybeOf(
    context,
  )?.profile;
  late final year = TextEditingController(
    text: start?.birthYear?.toString() ?? '',
  );
  late String? activity = start?.activity;
  String? error;

  @override
  void dispose() {
    year.dispose();
    super.dispose();
  }

  Future<void> save() async {
    String l(String k) => shellLabel(context, k);
    final now = DateTime.now().year;
    final y = int.tryParse(year.text.trim());
    if (y == null || y < now - 110 || y > now) {
      setState(() => error = l('energyYearError'));
      return;
    }
    if (activity == null) {
      setState(() => error = l('energyActivityError'));
      return;
    }
    await OnboardingScope.maybeOf(context)!.saveEnergy(y, activity!);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final scope = OnboardingScope.maybeOf(context);
    final p = scope?.profile;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(
            l('energyTitle'),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          Text(
            l('energySheetHint'),
            style: TextStyle(fontSize: 12.5, color: context.tf.muted),
          ),
          if (p?.bodyReference == null)
            OutlinedButton.icon(
              onPressed: () => showBodyReferenceSheet(context),
              icon: const Icon(Icons.accessibility_new),
              label: Text(l('energyPickTable')),
            ),
          if (p?.heightCm == null || currentWeight(p) == null)
            InfoNote(kind: NoteKind.tip, body: l('energyNeedBody')),
          TextField(
            key: const Key('energy-year'),
            controller: year,
            keyboardType: TextInputType.number,
            maxLength: 4,
            decoration: InputDecoration(
              labelText: l('energyYear'),
              helperText: l('energyYearHint'),
              counterText: '',
            ),
          ),
          Text(
            l('energyActivity'),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          RadioGroup<String>(
            groupValue: activity,
            onChanged: (v) => setState(() {
              activity = v;
              error = null;
            }),
            child: Column(
              children: [
                for (final a in activityLevels)
                  RadioListTile<String>(
                    value: a,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      l('activity_$a'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(l('activityHow_$a')),
                  ),
              ],
            ),
          ),
          if (error != null)
            Text(error!, style: const TextStyle(color: Color(0xffb4520f))),
          FilledButton(onPressed: save, child: Text(l('energySave'))),
          InfoNote(kind: NoteKind.source, body: l('energySource')),
        ],
      ),
    );
  }
}
