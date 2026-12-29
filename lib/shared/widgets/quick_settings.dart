import 'package:flutter/material.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/shared/widgets/scoped_route.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';

/// The ⚙️ beside a page title: opens that page's quick settings.
class SettingsGearButton extends StatelessWidget {
  final VoidCallback onPressed;
  const SettingsGearButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final label = shellLabel(context, 'quickSettings');
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onPressed,
        child: Material(
          color: context.tf.soft,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox.square(
              dimension: 48,
              child: Icon(
                Icons.settings_outlined,
                size: 22,
                color: context.tf.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A bottom sheet of quick settings. It opens over everything (the
/// floating bar included), takes at most 75% of the screen and scrolls
/// inside on small phones; on tall phones it fits without scrolling. The
/// rows rebuild with the answers, so a change shows at once.
Future<void> showQuickSettings(
  BuildContext context, {
  required String title,
  required WidgetBuilder rows,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  constraints: BoxConstraints(
    maxHeight: MediaQuery.sizeOf(context).height * .75,
    maxWidth: 560,
  ),
  builder: (_) => withProfileScopes(
    context,
    Builder(
      builder: (sheet) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewPaddingOf(sheet).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            rows(sheet),
            FilledButton(
              onPressed: () => Navigator.pop(sheet),
              child: Text(shellLabel(sheet, 'quickDone')),
            ),
          ],
        ),
      ),
    ),
  ),
);

/// One quick setting: a coloured emoji, the name, an optional value and
/// the control (switch, "Trocar", segments).
class QuickSettingRow extends StatelessWidget {
  final String emoji, title;
  final String? value;
  final Color? tint;
  final Widget? trailing;
  final VoidCallback? onTap;
  const QuickSettingRow({
    super.key,
    required this.emoji,
    required this.title,
    this.value,
    this.tint,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: context.tf.background,
    shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(16)),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        child: Row(
          spacing: 10,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tint ?? context.tf.soft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 17)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (value != null)
                    Text(
                      value!,
                      style: TextStyle(fontSize: 12, color: context.tf.muted),
                    ),
                ],
              ),
            ),
            ?trailing,
            if (trailing == null && onTap != null)
              Text(
                shellLabel(context, 'originChange'),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: context.tf.primary,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
