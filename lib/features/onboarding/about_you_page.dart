import 'dart:async';

import 'package:trainforge/features/nutrition/domain/eating_style.dart'
    show fastHasHours;
import 'package:trainforge/features/nutrition/domain/regional_foods.dart';
import 'package:flutter/material.dart';
import 'package:trainforge/features/nutrition/presentation/energy_views.dart';
import 'package:trainforge/features/body/presentation/body_figure.dart';
import 'package:trainforge/features/body/presentation/body_views.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/body/domain/body.dart';
import 'package:trainforge/features/nutrition/presentation/eating_style_cards.dart';
import 'package:trainforge/features/onboarding/body_reference_sheet.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';
import 'package:trainforge/shared/widgets/scoped_route.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';
import 'package:trainforge/shared/widgets/info_note.dart';

/// A speech bubble whose name changes by itself ("Oi, Rafa!"), with a few
/// dots floating around; still when motion is reduced.
class NameBubble extends StatefulWidget {
  const NameBubble({super.key});
  @override
  State<NameBubble> createState() => _NameBubbleState();
}

class _NameBubbleState extends State<NameBubble> {
  static const names = ['Rafa!', 'Bia!', 'Léo!', 'Dani!'];
  int i = 0;
  Timer? timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    timer?.cancel();
    if (!still) {
      timer = Timer.periodic(const Duration(seconds: 2), (_) {
        if (mounted) setState(() => i = (i + 1) % names.length);
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    excludeSemantics: true,
    child: SizedBox(
      height: 96,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final (left, top, size, color) in const [
            (-70.0, -26.0, 10.0, TrainForgeTheme.highlight),
            (66.0, -34.0, 7.0, TrainForgeTheme.accent),
            (82.0, 26.0, 8.0, TrainForgeTheme.primary),
          ])
            Transform.translate(
              offset: Offset(left, top),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: context.tf.surface,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1a142f2c),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${shellLabel(context, 'hiName')} ',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, .5),
                          end: Offset.zero,
                        ).animate(a),
                        child: child,
                      ),
                    ),
                    child: Text(
                      names[i],
                      key: ValueKey(i),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: TrainForgeTheme.highlight,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Name and pronoun chips, used by the first questions and "Sobre você".
class IdentityFields extends StatelessWidget {
  final TextEditingController name;
  final String? pronouns;
  final ValueChanged<String?> onPronouns;
  const IdentityFields({
    super.key,
    required this.name,
    required this.pronouns,
    required this.onPronouns,
  });
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        TextField(
          controller: name,
          maxLength: OnboardingProfile.nicknameMax,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: l('nickLabel'),
            counterText: '',
          ),
        ),
        Text(
          l('pronounsLabel'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in OnboardingProfile.pronounSets)
              ChoiceChip(
                label: Text(l('pronoun_$p')),
                selected: pronouns == p,
                showCheckmark: false,
                selectedColor: context.tf.primary,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: pronouns == p
                      ? context.tf.onPrimary
                      : context.tf.primary,
                ),
                onSelected: (on) => onPronouns(on ? p : null),
              ),
          ],
        ),
      ],
    );
  }
}

/// "Sobre você": every optional answer in one place, each line saying
/// where it is used; all stay on this phone.
class AboutYouPage extends StatelessWidget {
  const AboutYouPage({super.key});

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final scope = OnboardingScope.maybeOf(context);
    final p = scope?.profile;
    Future<void> sheet(Widget child) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => withProfileScopes(
        context,
        SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            20 + MediaQuery.paddingOf(context).bottom,
          ),
          child: child,
        ),
      ),
    );
    final styles = p?.eatingStyle ?? const <String>{};
    final rows = [
      (
        '👋',
        l('aboutName'),
        [
          p?.nickname ?? l('aboutNone'),
          if (p?.pronouns != null) l('pronoun_${p!.pronouns}'),
        ].join(' · '),
        () => sheet(const _IdentitySheet()),
      ),
      (
        '🧍',
        l('aboutTable'),
        p?.bodyReference == null
            ? l('aboutNone')
            : l('aboutTable_${p!.bodyReference}'),
        () => showBodyReferenceSheet(context),
      ),
      (
        '🎨',
        l('figureTitle'),
        p?.figureBody == null
            ? l('aboutNone')
            : [
                l('figureBody_${p!.figureBody}'),
                if (p.figureHair != null) l('figureHair_${p.figureHair}'),
                if (p.figureAge != null) l('figureAge_${p.figureAge}'),
              ].join(' · '),
        () => sheet(const FigurePicker()),
      ),
      (
        '🌍',
        l('aboutOrigin'),
        p?.origin == null ? l('aboutNone') : l('origin_${p!.origin}'),
        () => showOriginPicker(context),
      ),
      (
        '🍽',
        l('styleTitle'),
        styles.isEmpty
            ? l('aboutNone')
            : styles.map((s) => l('style_$s')).join(' · '),
        () => sheet(const EatingStyleCard()),
      ),
      if (HomeFoodsCard.shown(context))
        (
          '🏠',
          l('homeTitle'),
          (p?.homeRegions ?? const <String>{}).isEmpty
              ? l('aboutNone')
              : [
                  for (final r in brRegions)
                    if (p!.homeRegions.contains(r)) l('region_$r'),
                ].join(' · '),
          () => sheet(const HomeFoodsCard()),
        ),
      if (!HomeFoodsCard.shown(context))
        (
          '🌍',
          l('packTitle'),
          p?.foodPack == null ? l('aboutNone') : l('pack_${p!.foodPack}'),
          () => sheet(const FoodPackCard()),
        ),
      (
        '🌙',
        l('fastTitle'),
        p?.fastKind == null
            ? l('aboutNone')
            : [
                l('fast_${p!.fastKind}'),
                if (fastHasHours(p.fastKind!) &&
                    p.fastFrom != null &&
                    p.fastTo != null)
                  '${p.fastFrom}–${p.fastTo}',
              ].join(' · '),
        () => sheet(const FastingCard()),
      ),
      if (bodyAllowed(context))
        (
          '⚡',
          l('aboutEnergy'),
          p?.birthYear == null || p?.activity == null
              ? l('aboutNone')
              : '${p!.birthYear} · ${l('activity_${p.activity}')}',
          () => openEnergy(context),
        ),
    ];
    return FigmaRouteFrame(
      floating: true,
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          FigmaRouteFrame.floatingTop,
          20,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Text(
            l('aboutTitle'),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            l('aboutHint'),
            style: TextStyle(fontSize: 12.5, color: context.tf.muted),
          ),
          const SizedBox(height: 14),
          for (final (icon, title, value, open) in rows) ...[
            Material(
              color: context.tf.surface,
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.tf.soft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(icon, style: const TextStyle(fontSize: 18)),
                ),
                title: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(value),
                trailing: Icon(Icons.chevron_right, color: context.tf.primary),
                onTap: open,
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          TextButton(
            onPressed: scope == null
                ? null
                : () async {
                    final yes = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        content: Text(l('aboutClearAsk')),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text(l('measuresCancel')),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: Text(l('aboutClear')),
                          ),
                        ],
                      ),
                    );
                    if (yes == true) await scope.clearAbout();
                  },
            style: TextButton.styleFrom(foregroundColor: context.tf.warningInk),
            child: Text(l('aboutClear')),
          ),
        ],
      ),
    );
  }
}

class _IdentitySheet extends StatefulWidget {
  const _IdentitySheet();
  @override
  State<_IdentitySheet> createState() => _IdentitySheetState();
}

class _IdentitySheetState extends State<_IdentitySheet> {
  late final name = TextEditingController(
    text: OnboardingScope.maybeOf(context)?.profile?.nickname ?? '',
  );
  late String? pronouns = OnboardingScope.maybeOf(context)?.profile?.pronouns;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      Text(
        shellLabel(context, 'nickTitle'),
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
      IdentityFields(
        name: name,
        pronouns: pronouns,
        onPronouns: (p) => setState(() => pronouns = p),
      ),
      FilledButton(
        onPressed: () async {
          await OnboardingScope.maybeOf(
            context,
          )?.saveIdentity(name.text, pronouns);
          if (context.mounted) Navigator.pop(context);
        },
        child: Text(shellLabel(context, 'aboutSave')),
      ),
    ],
  );
}

/// "Origem" in a bottom sheet (Sobre você and ⚙️ of Corpo).
Future<void> showOriginPicker(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => withProfileScopes(
        context,
        SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            20 + MediaQuery.paddingOf(context).bottom,
          ),
          child: const _OriginPicker(),
        ),
      ),
    );

class _OriginPicker extends StatelessWidget {
  const _OriginPicker();
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final scope = OnboardingScope.maybeOf(context);
    final origin = scope?.profile?.origin;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(
          l('originTitle'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        InfoNote(kind: NoteKind.source, body: l('originHint')),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final o in bmiOrigins)
              ChoiceChip(
                label: Text(l('origin_$o')),
                selected: o == origin,
                showCheckmark: false,
                selectedColor: context.tf.primary,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: o == origin
                      ? context.tf.onPrimary
                      : context.tf.primary,
                ),
                onSelected: (_) async {
                  await scope?.saveOrigin(o);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
          ],
        ),
        InfoNote(kind: NoteKind.source, body: l('originNote')),
      ],
    );
  }
}
