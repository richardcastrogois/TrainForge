import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/body/domain/measures.dart';
import 'package:trainforge/features/legal/legal_controller.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';
import 'package:trainforge/shared/widgets/main_action.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0')}';

const _male =
    'M53 33 L67 33 L67 40 Q82 42 94 50 Q100 54 100 64 L106 116 Q107 122 101 122 '
    'L96 120 L89 74 L85 74 Q83 96 85 108 Q88 120 86 130 L82 220 Q80 226 72 224 '
    'L63 140 L57 140 L48 224 Q40 226 38 220 L34 130 Q32 120 35 108 Q37 96 35 74 '
    'L31 74 L24 120 L19 122 Q13 122 14 116 L20 64 Q20 54 26 50 Q38 42 53 40 Z';
const _female =
    'M55 34 L65 34 L65 40 Q78 42 88 50 Q93 55 93 64 L100 114 Q101 120 95 120 '
    'L90 118 L83 74 L80 74 Q78 92 82 104 Q92 118 90 132 L82 220 Q80 226 72 224 '
    'L63 142 L57 142 L48 224 Q40 226 38 220 L30 132 Q28 118 38 104 Q42 92 40 74 '
    'L37 74 L30 118 L25 120 Q19 120 20 114 L27 64 Q27 55 32 50 Q42 42 55 40 Z';
const _femaleHead =
    'M44 22 Q44 4 60 4 Q76 4 76 22 Q78 34 72 38 L48 38 Q42 34 44 22 Z';

/// Tape line of each site on the 120×230 body: x1, x2, y.
const _lines = {
  'male': {
    MeasureSite.neck: (52.0, 68.0, 37.0),
    MeasureSite.chest: (30.0, 90.0, 62.0),
    MeasureSite.arm: (18.0, 30.0, 84.0),
    MeasureSite.armFlexed: (18.0, 30.0, 78.0),
    MeasureSite.waist: (35.0, 85.0, 98.0),
    MeasureSite.abdomen: (35.0, 85.0, 109.0),
    MeasureSite.hip: (34.0, 86.0, 122.0),
    MeasureSite.thigh: (64.0, 84.0, 150.0),
    MeasureSite.calf: (65.0, 81.0, 190.0),
  },
  'female': {
    MeasureSite.neck: (54.0, 66.0, 37.0),
    MeasureSite.chest: (33.0, 87.0, 62.0),
    MeasureSite.arm: (25.0, 36.0, 84.0),
    MeasureSite.armFlexed: (25.0, 36.0, 78.0),
    MeasureSite.waist: (40.0, 80.0, 94.0),
    MeasureSite.abdomen: (39.0, 81.0, 108.0),
    MeasureSite.hip: (30.0, 90.0, 124.0),
    MeasureSite.thigh: (64.0, 86.0, 152.0),
    MeasureSite.calf: (65.0, 81.0, 190.0),
  },
};

/// The drawing is 280×250: the body in the middle, values beside the
/// lines (the arm on the left, the rest on the right).
const _boxW = 280.0, _boxH = 250.0, _bodyX = 80.0, _bodyScale = 1.05;

/// Where the right-hand labels start: past the hand (x 106 on the body).
const _labelColumn = _bodyX + 108 * _bodyScale;

/// The silhouette with dashed orange lines where the tape goes. Next to
/// each line: its value when there is one, otherwise the site's name, so
/// the person sees exactly where each number belongs. [focus] is drawn
/// thicker and the other lines fade.
class BodySilhouette extends StatelessWidget {
  final String reference;
  final Iterable<MeasureSite> sites;
  final Map<MeasureSite, String> values;
  final MeasureSite? focus;
  final double maxHeight;
  final bool labels;
  const BodySilhouette({
    super.key,
    required this.reference,
    required this.sites,
    this.values = const {},
    this.focus,
    this.maxHeight = 250,
    this.labels = true,
  });

  @override
  Widget build(BuildContext context) {
    final male = reference == 'male';
    final lines = _lines[male ? 'male' : 'female']!;
    final fill = _hex(context.tf.soft), stroke = _hex(context.tf.primary);
    final orange = _hex(TrainForgeTheme.highlight);
    final tape = StringBuffer();
    for (final site in sites) {
      final (x1, x2, y) = lines[site]!;
      final width = site == focus ? 4.5 : 2.6;
      final dim = focus != null && site != focus ? ' opacity="0.35"' : '';
      tape.write(
        '<line x1="${_bodyX + x1 * _bodyScale}" y1="${8 + y * _bodyScale}" '
        'x2="${_bodyX + x2 * _bodyScale}" y2="${8 + y * _bodyScale}" '
        'stroke="$orange" stroke-width="$width" stroke-dasharray="4 3" '
        'stroke-linecap="round"$dim/>',
      );
    }
    final head = male
        ? '<circle cx="60" cy="20" r="14"/>'
        : '<path d="$_femaleHead"/>';
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $_boxW $_boxH">'
        '<g transform="translate($_bodyX,8) scale($_bodyScale)" fill="$fill" '
        'stroke="$stroke" stroke-width="1.6">$head'
        '<path d="${male ? _male : _female}"/></g>$tape</svg>';
    return LayoutBuilder(
      builder: (context, box) {
        final width = [
          box.maxWidth,
          maxHeight * _boxW / _boxH,
        ].reduce((a, b) => a < b ? a : b);
        final k = width / _boxW;
        return Center(
          child: SizedBox(
            width: width,
            height: _boxH * k,
            child: Stack(
              children: [
                Positioned.fill(
                  child: SvgPicture.string(svg, excludeFromSemantics: true),
                ),
                if (labels)
                  for (final site in sites)
                    _label(context, site, lines[site]!, k),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _label(
    BuildContext context,
    MeasureSite site,
    (double, double, double) line,
    double k,
  ) {
    final (_, _, y) = line;
    final left = site == MeasureSite.arm || site == MeasureSite.armFlexed;
    // The two arm lines are close: spread their labels apart.
    final dy = site == MeasureSite.armFlexed
        ? -14.0
        : site == MeasureSite.arm
        ? 2.0
        : -7.0;
    final value = values[site];
    final focused = site == focus;
    final name = shellLabel(context, 'siteShort_${site.name}');
    return Positioned(
      // Right labels share one column past the widest part of the body;
      // arm labels end just before the arm.
      left: left ? 0 : _labelColumn * k,
      width: left ? (_bodyX + 14) * k : (_boxW - _labelColumn) * k,
      top: (8 + y * _bodyScale + dy) * k,
      child: MediaQuery.withNoTextScaling(
        child: Text.rich(
          TextSpan(
            children: [
              if (value != null)
                TextSpan(
                  text: '$value ',
                  style: TextStyle(
                    fontSize: 12.5 * k,
                    fontWeight: FontWeight.w800,
                    color: focused ? const Color(0xffc25a14) : context.tf.ink,
                  ),
                ),
              TextSpan(
                text: name,
                style: TextStyle(
                  fontSize: 10 * k,
                  fontWeight: focused ? FontWeight.w800 : FontWeight.w600,
                  color: focused ? const Color(0xffc25a14) : context.tf.muted,
                ),
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.fade,
          softWrap: false,
          textAlign: left ? TextAlign.right : TextAlign.left,
        ),
      ),
    );
  }
}

String _cm(BuildContext context, double v) => NumberFormat(
  '0.#',
  Localizations.localeOf(context).toLanguageTag(),
).format(v);

String _signedCm(BuildContext context, double v) =>
    '${v > 0
        ? '+'
        : v < 0
        ? '−'
        : ''}${_cm(context, v.abs())}';

String _ratio(BuildContext context, double v) => NumberFormat(
  '0.00',
  Localizations.localeOf(context).toLanguageTag(),
).format(v);

String _day(BuildContext context, DateTime d) =>
    DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag()).format(d);

/// Pages pushed from Corpo keep the profile and consent scopes.
Future<T?> _push<T>(BuildContext context, Widget page) {
  final scope = OnboardingScope.maybeOf(context);
  final legal = LegalScope.maybeOf(context);
  return Navigator.push<T>(
    context,
    MaterialPageRoute(
      builder: (_) {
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
      },
    ),
  );
}

/// The value of [site] in the last record before [day] that has it.
(DateTime, double)? _previous(
  List<Measurement> all,
  MeasureSite site,
  DateTime day,
) {
  (DateTime, double)? found;
  for (final m in all) {
    if (!m.day.isBefore(day)) break;
    final v = m.cm[site];
    if (v != null) found = (m.day, v);
  }
  return found;
}

/// "Medidas" on Corpo. Without a silhouette: the choice. Without any
/// record, or after "+ Nova medição": empty boxes to fill, the last value
/// in grey only as a reference. Otherwise: the latest values with their
/// change, waist ÷ height and waist ÷ hip on their bands. The silhouette
/// is always below, with each value beside its line.
class MeasuresCard extends StatefulWidget {
  final DateTime Function() now;
  const MeasuresCard({super.key, this.now = DateTime.now});
  @override
  State<MeasuresCard> createState() => _MeasuresCardState();
}

class _MeasuresCardState extends State<MeasuresCard> {
  bool adding = false;

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final scope = OnboardingScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    final profile = scope.profile;
    // "Não sei" has no silhouette: Medidas asks for one to draw.
    final reference =
        OnboardingProfile.bodyReferences.contains(profile?.bodyReference)
        ? profile!.bodyReference
        : null;
    final full = profile?.measureFull ?? false;
    final all = profile?.measures ?? const <Measurement>[];
    final sites = full ? MeasureSite.full : MeasureSite.basic;
    final muted = TextStyle(fontSize: 12, color: context.tf.muted);
    final drafting = reference != null && (adding || all.isEmpty);
    final header = Row(
      children: [
        Expanded(
          child: Text(
            l('measuresTitle'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ),
        if (reference != null)
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: _Segment(
                options: [l('measuresBasic'), l('measuresFull')],
                selected: full ? 1 : 0,
                onSelect: (i) => scope.saveMeasureFull(i == 1),
              ),
            ),
          ),
      ],
    );
    if (reference == null) {
      return _Box(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            header,
            Text(
              l('measuresPick'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Row(
              spacing: 10,
              children: [
                for (final r in OnboardingProfile.bodyReferences)
                  Expanded(
                    child: _PickBody(
                      reference: r,
                      label: l('body_$r'),
                      onTap: () => scope.saveBodyReference(r),
                    ),
                  ),
              ],
            ),
            Text(l('measuresPickHint'), style: muted),
          ],
        ),
      );
    }
    final bodyChip = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: ActionChip(
            avatar: const Icon(Icons.swap_horiz, size: 16),
            tooltip: l(
              'measuresBodyChip',
            ).replaceAll('{b}', l('body_$reference')),
            // The body's name only, so it fits beside Básico/Completo.
            label: Text(l('body_$reference'), overflow: TextOverflow.ellipsis),
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: context.tf.primary,
            ),
            backgroundColor: context.tf.soft,
            side: BorderSide.none,
            shape: const StadiumBorder(),
            onPressed: () => scope.saveBodyReference(
              reference == 'male' ? 'female' : 'male',
            ),
          ),
        ),
        IconButton(
          tooltip: l('measuresSources'),
          icon: Icon(Icons.info_outline, color: context.tf.muted),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(l('measuresSources')),
              content: Text(l('measuresSource')),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(MaterialLocalizations.of(context).okButtonLabel),
                ),
              ],
            ),
          ),
        ),
      ],
    );
    if (drafting) {
      return _Box(
        child: MeasureEditor(
          key: ValueKey('draft-$full-$reference'),
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [header, const SizedBox(height: 4), bodyChip],
          ),
          reference: reference,
          sites: sites,
          initial: const {},
          history: all,
          saveLabel: l('measuresSaveToday'),
          onCancel: all.isEmpty ? null : () => setState(() => adding = false),
          onSave: (values) async {
            final now = widget.now();
            await scope.saveMeasurement(
              Measurement(DateTime(now.year, now.month, now.day), values),
            );
            if (mounted) setState(() => adding = false);
          },
        ),
      );
    }
    final latest = latestMeasures(all);
    final whtr = waistToHeight(
      latest[MeasureSite.waist]?.$2,
      profile?.heightCm,
    );
    final whr = waistToHip(
      latest[MeasureSite.waist]?.$2,
      latest[MeasureSite.hip]?.$2,
    );
    final cutoff = waistHipCutoff(reference);
    final fat = navyBodyFat(
      reference: reference,
      heightCm: profile?.heightCm,
      neck: latest[MeasureSite.neck]?.$2,
      waist: latest[MeasureSite.waist]?.$2,
      abdomen: latest[MeasureSite.abdomen]?.$2,
      hip: latest[MeasureSite.hip]?.$2,
    );
    return _Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l('measuresTitle'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Flexible(
                child: ActionChip(
                  avatar: Icon(Icons.add, size: 16, color: context.tf.primary),
                  label: Text(
                    l('measuresNew'),
                    overflow: TextOverflow.ellipsis,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: context.tf.primary,
                  ),
                  backgroundColor: context.tf.soft,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  onPressed: () => setState(() => adding = true),
                ),
              ),
            ],
          ),
          // After 7 days without measuring (the reminder can be turned off).
          if ((profile?.measureReminder ?? true) &&
              measureDue(all, widget.now()))
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: TrainForgeTheme.highlight.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  l('measureDue'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xffb4520f),
                  ),
                ),
              ),
            ),
          Row(
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: _Segment(
                    options: [l('measuresBasic'), l('measuresFull')],
                    selected: full ? 1 : 0,
                    onSelect: (i) => scope.saveMeasureFull(i == 1),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(child: bodyChip),
            ],
          ),
          _Tiles(
            children: [
              for (final site in sites)
                _ValueTile(
                  name: l('site_${site.name}'),
                  value: latest[site] == null
                      ? null
                      : '${_cm(context, latest[site]!.$2)} cm',
                  change: () {
                    final now = latest[site];
                    if (now == null) return null;
                    final before = _previous(all, site, now.$1);
                    if (before == null) return null;
                    return l('measuresSince')
                        .replaceAll(
                          '{d}',
                          _signedCm(context, now.$2 - before.$2),
                        )
                        .replaceAll('{date}', _day(context, before.$1));
                  }(),
                ),
            ],
          ),
          if (latest[MeasureSite.waist] != null)
            whtr == null
                ? Text(l('whtrNeedHeight'), style: muted)
                : _WhtrBar(value: whtr),
          // Estimated body fat: only with every site its equation needs.
          if (fat != null)
            DecoratedBox(
              decoration: BoxDecoration(
                color: context.tf.soft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l('fatTitle'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      l('fatValue')
                          .replaceAll('{v}', fat.round().toString())
                          .replaceAll('{e}', _cm(context, navyError)),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(l('fatNote'), style: muted),
                  ],
                ),
              ),
            )
          else if (full)
            Text(l('fatNeeds_$reference'), style: muted),
          if (whr != null && cutoff != null)
            Text(
              '${l('whr')}: ${_ratio(context, whr)} · '
              '${(whr >= cutoff ? l('whrRisk') : l('whrOk')).replaceAll('{c}', _ratio(context, cutoff))}',
              style: muted,
            ),
          BodySilhouette(
            reference: reference,
            sites: sites,
            values: {
              for (final site in sites)
                if (latest[site] != null) site: _cm(context, latest[site]!.$2),
            },
            maxHeight: full ? 250 : 210,
          ),
          if (all.length >= 2)
            TextButton(
              onPressed: () => _push<void>(context, const MeasureComparePage()),
              child: Text(l('measuresCompare')),
            ),
        ],
      ),
    );
  }
}

/// Boxes to fill (a new record, or a day being edited) with the
/// silhouette below: the focused box highlights its line and shows how to
/// measure. Empty boxes are left out of the record.
class MeasureEditor extends StatefulWidget {
  final Widget? header;
  final String reference;
  final List<MeasureSite> sites;
  final Map<MeasureSite, double> initial;

  /// Earlier records: the last value of each site shows in grey.
  final List<Measurement> history;
  final String saveLabel;
  final Future<void> Function(Map<MeasureSite, double> values) onSave;
  final VoidCallback? onCancel;
  const MeasureEditor({
    super.key,
    this.header,
    required this.reference,
    required this.sites,
    required this.initial,
    required this.history,
    required this.saveLabel,
    required this.onSave,
    this.onCancel,
  });
  @override
  State<MeasureEditor> createState() => _MeasureEditorState();
}

class _MeasureEditorState extends State<MeasureEditor> {
  late final fields = {
    for (final site in widget.sites)
      site: TextEditingController(
        text: widget.initial[site] == null ? '' : _plain(widget.initial[site]!),
      ),
  };
  late final nodes = {for (final site in widget.sites) site: FocusNode()};
  MeasureSite? focus;
  final errors = <MeasureSite>{};
  bool saving = false;

  static String _plain(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

  @override
  void initState() {
    super.initState();
    for (final e in nodes.entries) {
      e.value.addListener(() {
        if (e.value.hasFocus) setState(() => focus = e.key);
      });
    }
    for (final c in fields.values) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    for (final n in nodes.values) {
      n.dispose();
    }
    super.dispose();
  }

  double? _read(MeasureSite site) =>
      double.tryParse(fields[site]!.text.trim().replaceAll(',', '.'));

  Future<void> save() async {
    final values = <MeasureSite, double>{};
    errors.clear();
    for (final site in widget.sites) {
      if (fields[site]!.text.trim().isEmpty) continue;
      final v = _read(site);
      if (v == null || v < Measurement.minCm || v > Measurement.maxCm) {
        errors.add(site);
      } else {
        values[site] = (v * 10).round() / 10;
      }
    }
    if (errors.isNotEmpty || values.isEmpty) {
      setState(() {});
      return;
    }
    setState(() => saving = true);
    await widget.onSave(values);
    if (mounted) setState(() => saving = false);
  }

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final latest = latestMeasures(widget.history);
    final filled = {
      for (final site in widget.sites)
        if (_read(site) != null) site: _cm(context, _read(site)!),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        ?widget.header,
        _Tiles(
          children: [
            for (final (i, site) in widget.sites.indexed)
              _InputTile(
                name: l('site_${site.name}'),
                controller: fields[site]!,
                node: nodes[site]!,
                focused: focus == site,
                error: errors.contains(site),
                last: latest[site] == null
                    ? null
                    : l('measuresLast')
                          .replaceAll('{v}', _cm(context, latest[site]!.$2))
                          .replaceAll('{d}', _day(context, latest[site]!.$1)),
                last1: i == widget.sites.length - 1,
                onNext: () {
                  if (i < widget.sites.length - 1) {
                    nodes[widget.sites[i + 1]]!.requestFocus();
                  } else {
                    FocusScope.of(context).unfocus();
                  }
                },
              ),
          ],
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Row(
            key: ValueKey(focus),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The arm gets its own drawing: hanging loose, the tape
              // halfway between the shoulder and the elbow.
              if (focus == MeasureSite.arm && errors.isEmpty) ...[
                const _ArmHint(),
                const SizedBox(width: 10),
              ],
              Expanded(child: _tip(context, l)),
            ],
          ),
        ),
        BodySilhouette(
          reference: widget.reference,
          sites: widget.sites,
          values: filled,
          focus: focus,
          maxHeight: widget.sites.length > 2 ? 250 : 210,
        ),
        _actions(context, l, filled),
      ],
    );
  }

  Widget _tip(BuildContext context, String Function(String) l) => Text(
    errors.isNotEmpty
        ? l('measureInvalid')
        : focus == null
        ? l('measuresTapHint')
        : '${l('site_${focus!.name}')}: ${l('siteHow_${focus!.name}')}',
    style: TextStyle(
      fontSize: 12.5,
      height: 1.4,
      fontWeight: focus == null && errors.isEmpty
          ? FontWeight.w400
          : FontWeight.w700,
      color: focus == null && errors.isEmpty
          ? context.tf.muted
          : const Color(0xffc25a14),
    ),
  );

  Widget _actions(
    BuildContext context,
    String Function(String) l,
    Map<MeasureSite, String> filled,
  ) => Row(
    children: [
      if (widget.onCancel != null)
        TextButton(
          onPressed: saving ? null : widget.onCancel,
          child: Text(l('measuresCancel')),
        ),
      const SizedBox(width: 8),
      Expanded(
        child: MainAction(
          label: widget.saveLabel,
          icon: Icons.check,
          onPressed: saving || filled.isEmpty ? null : save,
        ),
      ),
    ],
  );
}

/// The relaxed arm on its own: hanging loose, shoulder and elbow marked,
/// the tape halfway between them (ISAK).
class _ArmHint extends StatelessWidget {
  const _ArmHint();
  @override
  Widget build(BuildContext context) {
    final fill = _hex(context.tf.surface), stroke = _hex(context.tf.primary);
    final dot = _hex(context.tf.muted),
        orange = _hex(TrainForgeTheme.highlight);
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 80 90">'
      '<path d="M30 8 Q40 4 46 10 L48 40 Q49 60 46 82 L36 82 Q33 60 33 40 Z" '
      'fill="$fill" stroke="$stroke" stroke-width="2"/>'
      '<line x1="28" y1="44" x2="53" y2="44" stroke="$orange" '
      'stroke-width="3.5" stroke-dasharray="4 3" stroke-linecap="round"/>'
      '<circle cx="40" cy="10" r="3.5" fill="$dot"/>'
      '<circle cx="41" cy="76" r="3.5" fill="$dot"/></svg>',
      width: 56,
      height: 64,
      excludeFromSemantics: true,
    );
  }
}

class _Box extends StatelessWidget {
  final Widget child;
  const _Box({required this.child});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: context.tf.surface,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22)),
    ),
    child: Padding(padding: const EdgeInsets.all(14), child: child),
  );
}

/// Boxes two per row (one per row when the card is very narrow).
class _Tiles extends StatelessWidget {
  final List<Widget> children;
  const _Tiles({required this.children});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns = box.maxWidth < 220 ? 1 : 2;
      final width = (box.maxWidth - 8 * (columns - 1)) / columns;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [for (final c in children) SizedBox(width: width, child: c)],
      );
    },
  );
}

class _ValueTile extends StatelessWidget {
  final String name;
  final String? value, change;
  const _ValueTile({required this.name, this.value, this.change});
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 62),
    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
    decoration: BoxDecoration(
      color: context.tf.soft,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: TextStyle(fontSize: 11.5, color: context.tf.muted)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value ?? '—',
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
        ),
        if (change != null)
          Text(
            change!,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: context.tf.primary,
            ),
          ),
      ],
    ),
  );
}

class _InputTile extends StatelessWidget {
  final String name;
  final String? last;
  final TextEditingController controller;
  final FocusNode node;
  final bool focused, error, last1;
  final VoidCallback onNext;
  const _InputTile({
    required this.name,
    required this.controller,
    required this.node,
    required this.focused,
    required this.error,
    required this.last1,
    required this.onNext,
    this.last,
  });
  @override
  Widget build(BuildContext context) {
    const orange = Color(0xffc25a14);
    return GestureDetector(
      onTap: node.requestFocus,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(minHeight: 62),
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
        decoration: BoxDecoration(
          color: focused ? context.tf.surface : context.tf.soft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            width: 2,
            color: error
                ? Theme.of(context).colorScheme.error
                : focused
                ? TrainForgeTheme.highlight
                : Colors.transparent,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: context.tf.muted),
            ),
            TextField(
              controller: controller,
              focusNode: node,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: last1
                  ? TextInputAction.done
                  : TextInputAction.next,
              onSubmitted: (_) => onNext(),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                LengthLimitingTextInputFormatter(5),
              ],
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 2),
                hintText: shellLabel(context, 'measuresAdd'),
                hintStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: orange,
                ),
                suffixText: controller.text.isEmpty ? null : 'cm',
              ),
            ),
            if (last != null)
              Text(
                last!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.5, color: context.tf.muted),
              ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final List<String> options;
  final int selected;
  final ValueChanged<int> onSelect;
  const _Segment({
    required this.options,
    required this.selected,
    required this.onSelect,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: context.tf.soft,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, o) in options.indexed)
          Semantics(
            button: true,
            selected: i == selected,
            child: GestureDetector(
              onTap: () => onSelect(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                constraints: const BoxConstraints(minHeight: 36),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: i == selected ? context.tf.primary : null,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  o,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: i == selected
                        ? context.tf.onPrimary
                        : context.tf.primary,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _PickBody extends StatelessWidget {
  final String reference, label;
  final VoidCallback onTap;
  const _PickBody({
    required this.reference,
    required this.label,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: context.tf.soft,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Column(
            children: [
              BodySilhouette(
                reference: reference,
                sites: MeasureSite.basic,
                maxHeight: 130,
                labels: false,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: context.tf.primary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: context.tf.primary,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    shellLabel(context, 'measuresUse'),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: context.tf.onPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Waist ÷ height on the NICE bands: green, amber, orange.
class _WhtrBar extends StatelessWidget {
  final double value;
  const _WhtrBar({required this.value});
  static const lo = .35, hi = .7;
  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final band = WaistHeightBand.of(value);
    final at = ((value - lo) / (hi - lo)).clamp(0.0, 1.0);
    const cuts = [lo, .5, .6, hi];
    const colors = [Color(0xff9fc9a8), Color(0xffffd7b5), Color(0xfff6b39a)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${l('whtr')}: ${_ratio(context, value)} ',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              TextSpan(
                text: '· ${l('whtr_${band.name}')}',
                style: TextStyle(color: context.tf.muted),
              ),
            ],
          ),
          style: const TextStyle(fontSize: 13),
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, box) => SizedBox(
            height: 16,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 4,
                  height: 8,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Row(
                      children: [
                        for (var i = 0; i < 3; i++)
                          Expanded(
                            flex: ((cuts[i + 1] - cuts[i]) * 100).round(),
                            child: ColoredBox(color: colors[i]),
                          ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: (box.maxWidth * at - 8).clamp(0, box.maxWidth - 16),
                  top: 0,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: TrainForgeTheme.highlight,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "Comparar": every site on the latest day against about four weeks
/// before (or the first day), with the weight of the same days.
class MeasureComparePage extends StatelessWidget {
  const MeasureComparePage({super.key});

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final profile = OnboardingScope.maybeOf(context)?.profile;
    final all = profile?.measures ?? const <Measurement>[];
    if (all.length < 2) return const SizedBox.shrink();
    final last = all.last.day;
    final target = last.subtract(const Duration(days: 28));
    final before = all
        .lastWhere((m) => !m.day.isAfter(target), orElse: () => all.first)
        .day;
    final weighIns = profile?.weighIns ?? const [];
    double? weightOn(DateTime day) {
      double? kg;
      for (final w in weighIns) {
        if (w.day.isAfter(day)) break;
        kg = w.kg;
      }
      return kg;
    }

    Widget row(String name, double? now, double? then, String unit) {
      final delta = now == null || then == null ? null : now - then;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Expanded(child: Text(name)),
            const SizedBox(width: 8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  now == null ? '—' : '${_cm(context, now)} $unit',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                delta == null ? '' : _signedCm(context, delta),
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: delta == null || delta.abs() < .05
                      ? context.tf.muted
                      : context.tf.primary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final waistNow = measureOn(all, MeasureSite.waist, last);
    final waistThen = measureOn(all, MeasureSite.waist, before);
    final grew = [
      for (final site in [MeasureSite.arm, MeasureSite.thigh])
        if ((measureOn(all, site, last) ?? 0) >
            (measureOn(all, site, before) ?? double.infinity))
          l('site_${site.name}').toLowerCase(),
    ];
    final reading =
        waistNow != null &&
            waistThen != null &&
            waistNow < waistThen &&
            grew.isNotEmpty
        ? l('compareRead').replaceAll('{s}', grew.join(' / '))
        : null;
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
            l('compareTitle'),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            '${_day(context, last)} × ${_day(context, before)}',
            style: TextStyle(color: context.tf.muted),
          ),
          const SizedBox(height: 12),
          _Box(
            child: Column(
              children: [
                for (final site in MeasureSite.values)
                  if (measureOn(all, site, last) != null)
                    row(
                      l('site_${site.name}'),
                      measureOn(all, site, last),
                      measureOn(all, site, before),
                      'cm',
                    ),
                row(l('compareWeight'), weightOn(last), weightOn(before), 'kg'),
              ],
            ),
          ),
          if (reading != null) ...[
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                color: context.tf.soft,
                borderRadius: BorderRadius.circular(16),
                border: Border(
                  left: BorderSide(color: context.tf.primary, width: 4),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(reading, style: const TextStyle(height: 1.4)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Medidas" in the history: one chip per measured site picks the chart
/// (the waist with the half-height line), then every record, newest
/// first; a record opens its day.
class MeasuresHistoryView extends StatefulWidget {
  const MeasuresHistoryView({super.key});
  @override
  State<MeasuresHistoryView> createState() => _MeasuresHistoryViewState();
}

class _MeasuresHistoryViewState extends State<MeasuresHistoryView> {
  MeasureSite site = MeasureSite.waist;

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final profile = OnboardingScope.maybeOf(context)?.profile;
    final all = profile?.measures ?? const <Measurement>[];
    final muted = TextStyle(fontSize: 12, color: context.tf.muted);
    if (all.isEmpty) {
      return _Box(child: Text(l('measuresHistoryEmpty'), style: muted));
    }
    final measured = [
      for (final s in MeasureSite.values)
        if (all.any((m) => m.cm.containsKey(s))) s,
    ];
    final shown = measured.contains(site) ? site : measured.first;
    final points = [
      for (final m in all)
        if (m.cm[shown] != null) (m.day, m.cm[shown]!),
    ];
    final height = profile?.heightCm;
    final half = shown == MeasureSite.waist && height != null
        ? height / 2
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final s in measured)
              ChoiceChip(
                label: Text(l('site_${s.name}')),
                selected: s == shown,
                showCheckmark: false,
                selectedColor: context.tf.primary,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: s == shown ? context.tf.onPrimary : context.tf.primary,
                ),
                onSelected: (_) => setState(() => site = s),
              ),
          ],
        ),
        _Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l('site_${shown.name}'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 140,
                child: CustomPaint(
                  painter: _SitePainter(
                    points: points,
                    reference: half,
                    line: context.tf.primary,
                    accent: TrainForgeTheme.highlight,
                    grid: context.tf.soft,
                  ),
                ),
              ),
              if (half != null)
                Text(
                  l('measuresHalfHeight').replaceAll('{v}', _cm(context, half)),
                  style: muted,
                ),
              if (points.length >= 2)
                Text(
                  l('measuresTotalChange')
                      .replaceAll(
                        '{d}',
                        _signedCm(context, points.last.$2 - points.first.$2),
                      )
                      .replaceAll('{date}', _day(context, points.first.$1)),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: context.tf.primary,
                  ),
                ),
            ],
          ),
        ),
        _Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l('measuresRecords'),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              for (final m in all.reversed)
                InkWell(
                  onTap: () => _push<void>(context, MeasureDayPage(day: m.day)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            DateFormat.yMMMd(
                              Localizations.localeOf(context).toLanguageTag(),
                            ).format(m.day),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            m.cm[shown] == null
                                ? l(
                                    'measuresSitesCount',
                                  ).replaceAll('{n}', '${m.cm.length}')
                                : '${_cm(context, m.cm[shown]!)} cm',
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        Icon(Icons.chevron_right, color: context.tf.muted),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SitePainter extends CustomPainter {
  final List<(DateTime, double)> points;
  final double? reference;
  final Color line, accent, grid;
  const _SitePainter({
    required this.points,
    required this.reference,
    required this.line,
    required this.accent,
    required this.grid,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final values = [for (final p in points) p.$2, ?reference];
    var lo = values.reduce((a, b) => a < b ? a : b);
    var hi = values.reduce((a, b) => a > b ? a : b);
    if (hi - lo < 4) {
      lo -= 2;
      hi += 2;
    }
    final first = points.first.$1, last = points.last.$1;
    final span = last.difference(first).inDays.toDouble();
    Offset at(DateTime d, double v) => Offset(
      span == 0
          ? size.width / 2
          : 8 + (size.width - 16) * d.difference(first).inDays / span,
      8 + (size.height - 16) * (1 - (v - lo) / (hi - lo)),
    );
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = 8 + (size.height - 16) * i / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    if (reference != null) {
      final y = at(first, reference!).dy;
      final dash = Paint()
        ..color = accent
        ..strokeWidth = 1.5;
      for (var x = 0.0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y), dash);
      }
    }
    final path = Path();
    for (final (i, p) in points.indexed) {
      final o = at(p.$1, p.$2);
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
    for (final (i, p) in points.indexed) {
      canvas.drawCircle(
        at(p.$1, p.$2),
        i == points.length - 1 ? 5 : 3,
        Paint()..color = i == points.length - 1 ? accent : line,
      );
    }
  }

  @override
  bool shouldRepaint(_SitePainter old) =>
      old.points != points || old.reference != reference;
}

/// One day of the history: its boxes and silhouette, to check, edit or
/// delete.
class MeasureDayPage extends StatelessWidget {
  final DateTime day;
  const MeasureDayPage({super.key, required this.day});

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final scope = OnboardingScope.maybeOf(context);
    final profile = scope?.profile;
    final all = profile?.measures ?? const <Measurement>[];
    final record = all.where((m) => DateUtils.isSameDay(m.day, day));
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
            l('measuresDayTitle').replaceAll(
              '{d}',
              DateFormat.yMMMd(
                Localizations.localeOf(context).toLanguageTag(),
              ).format(day),
            ),
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          if (record.isEmpty || scope == null)
            Text(l('measuresHistoryEmpty'))
          else ...[
            _Box(
              child: MeasureEditor(
                reference: profile?.bodyReference ?? 'female',
                sites: [
                  for (final s in MeasureSite.values)
                    if (record.single.cm.containsKey(s) ||
                        (profile?.measureFull ?? false) ||
                        MeasureSite.basic.contains(s))
                      s,
                ],
                initial: record.single.cm,
                history: [
                  for (final m in all)
                    if (m.day.isBefore(day)) m,
                ],
                saveLabel: l('measuresEditSave'),
                onSave: (values) async {
                  await scope.replaceMeasurementDay(Measurement(day, values));
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () async {
                final yes = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    content: Text(l('measuresDeleteAsk')),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(l('measuresCancel')),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(l('measuresDelete')),
                      ),
                    ],
                  ),
                );
                if (yes != true) return;
                await scope.deleteMeasurement(day);
                if (context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.delete_outline),
              label: Text(l('measuresDelete')),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
