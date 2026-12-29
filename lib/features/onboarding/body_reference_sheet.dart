import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/body/domain/measures.dart';
import 'package:trainforge/features/body/presentation/measures_views.dart';
import 'package:trainforge/features/nutrition/domain/food_goals.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/shared/widgets/info_note.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';

/// "Qual tabela usar na sua água?": health tables come in a female and a
/// male version (EFSA 2010), so the person picks by their body today, not
/// by gender; "Não sei" uses the midpoint. The same choice draws the
/// silhouette in Medidas. Closing without a choice counts as "Não sei", so
/// the question is not asked again (it stays editable in "Sobre você").
Future<void> showBodyReferenceSheet(BuildContext context) async {
  final scope = OnboardingScope.maybeOf(context);
  if (scope == null) return;
  final picked = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (context) =>
        _BodyReferenceSheet(current: scope.profile?.bodyReference),
  );
  await scope.saveBodyReference(
    picked ?? scope.profile?.bodyReference ?? 'neutral',
  );
}

class _BodyReferenceSheet extends StatefulWidget {
  final String? current;
  const _BodyReferenceSheet({required this.current});
  @override
  State<_BodyReferenceSheet> createState() => _BodyReferenceSheetState();
}

class _BodyReferenceSheetState extends State<_BodyReferenceSheet> {
  late String? picked = widget.current;

  /// The choice is shown selected for a moment before the sheet closes, so
  /// the person sees that the tap worked.
  Future<void> pick(String reference) async {
    setState(() => picked = reference);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    await Future<void>.delayed(Duration(milliseconds: still ? 0 : 420));
    if (mounted) Navigator.pop(context, reference);
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final format = NumberFormat(
      '0.0',
      Localizations.localeOf(context).toLanguageTag(),
    );
    String liters(String? reference) =>
        '${format.format(FoodGoal.waterMl(reference) / 1000)} L';
    final muted = TextStyle(
      fontSize: 12.5,
      color: context.tf.muted,
      height: 1.4,
    );
    final unknown = picked == 'neutral';
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(
            l('refTitle'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          Text(l('refHint'), style: muted),
          Row(
            spacing: 10,
            children: [
              for (final r in OnboardingProfile.bodyReferences)
                Expanded(
                  child: _Choice(
                    reference: r,
                    value: liters(r),
                    label: l('refTable_$r'),
                    selected: picked == r,
                    onTap: () => pick(r),
                  ),
                ),
            ],
          ),
          Semantics(
            button: true,
            selected: unknown,
            child: Material(
              color: unknown ? context.tf.primary : context.tf.soft,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => pick('neutral'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 14,
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (unknown) const TextSpan(text: '✓ '),
                        TextSpan(text: '${l('refUnknown')} '),
                        TextSpan(
                          text: liters('neutral'),
                          style: TextStyle(
                            color: unknown
                                ? context.tf.onPrimary
                                : context.tf.warningInk,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: unknown
                          ? context.tf.onPrimary
                          : context.tf.primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          InfoNote(
            kind: NoteKind.tip,
            title: l('refHormonesTitle'),
            body: l('refHormones'),
          ),
          InfoNote(kind: NoteKind.source, body: l('refSource')),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  final String reference, value, label;
  final bool selected;
  final VoidCallback onTap;
  const _Choice({
    required this.reference,
    required this.value,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '$value, $label',
    excludeSemantics: true,
    onTap: onTap,
    child: Material(
      color: selected ? context.tf.surface : context.tf.soft,
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? context.tf.primary : Colors.transparent,
          width: 2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            children: [
              SizedBox(
                height: 22,
                child: AnimatedOpacity(
                  opacity: selected ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: CircleAvatar(
                    radius: 11,
                    backgroundColor: context.tf.primary,
                    child: Icon(
                      Icons.check,
                      size: 14,
                      color: context.tf.onPrimary,
                    ),
                  ),
                ),
              ),
              BodySilhouette(
                reference: reference,
                sites: MeasureSite.basic,
                maxHeight: 110,
                labels: false,
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: context.tf.warningInk,
                ),
              ),
              Text(
                label,
                style: TextStyle(fontSize: 12, color: context.tf.muted),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
