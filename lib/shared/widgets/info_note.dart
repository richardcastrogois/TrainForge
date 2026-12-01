import 'package:flutter/material.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';

/// The kinds of explanatory text in the app, always labelled so the person
/// knows what they are reading:
/// * [tip]: optional advice that helps ("Dica").
/// * [warning]: something to take care of ("Atenção").
/// * [source]: where a number comes from ("Fonte"), small and quiet.
enum NoteKind { tip, warning, source }

/// One explanatory note: an icon, the kind's label (and an optional
/// title), then the text. Use it instead of loose grey paragraphs.
class InfoNote extends StatelessWidget {
  final NoteKind kind;
  final String? title;
  final String body;
  final VoidCallback? onTap;
  const InfoNote({
    super.key,
    required this.kind,
    required this.body,
    this.title,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    final (icon, label, fill, ink) = switch (kind) {
      NoteKind.tip => ('💡', l('noteTip'), context.tf.soft, context.tf.primary),
      NoteKind.warning => (
        '⚠️',
        l('noteWarning'),
        TrainForgeTheme.highlight.withValues(alpha: .14),
        const Color(0xffb4520f),
      ),
      NoteKind.source => ('📚', l('noteSource'), null, context.tf.muted),
    };
    final muted = TextStyle(
      fontSize: 12.5,
      height: 1.4,
      color: context.tf.muted,
    );
    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(icon, style: const TextStyle(fontSize: 15)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: label,
                      style: TextStyle(fontWeight: FontWeight.w800, color: ink),
                    ),
                    if (title != null)
                      TextSpan(
                        text: ' · $title',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: context.tf.ink,
                        ),
                      ),
                  ],
                ),
                style: const TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 2),
              Text(body, style: muted),
            ],
          ),
        ),
        if (onTap != null)
          Icon(Icons.chevron_right, size: 18, color: context.tf.muted),
      ],
    );
    final padded = Padding(
      padding: fill == null
          ? const EdgeInsets.symmetric(vertical: 4)
          : const EdgeInsets.all(10),
      child: content,
    );
    return Material(
      color: fill ?? Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? padded : InkWell(onTap: onTap, child: padded),
    );
  }
}
