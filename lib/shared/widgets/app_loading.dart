import 'package:trainforge/core/motion/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:trainforge/shared/widgets/skeleton.dart';

/// Indeterminate status: never implies a fabricated percentage or completed action.
class AppProgress extends StatelessWidget {
  final String label;
  const AppProgress({super.key, required this.label});
  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    liveRegion: true,
    child: ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (AppMotion.reduced(context))
              Divider(
                color: Theme.of(context).colorScheme.primary,
                thickness: 2,
              )
            else
              const LinearProgressIndicator(
                minHeight: 3,
                borderRadius: BorderRadius.all(Radius.circular(3)),
              ),
            const SizedBox(height: 8),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    ),
  );
}

/// A whole page that is still loading: the shape of its cards, shown only
/// when the load is slow (see [Skeleton]).
class AppLoading extends StatelessWidget {
  final String label;
  const AppLoading({super.key, required this.label});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SkeletonPage(label: label),
      ),
    ),
  );
}

/// The two metric tiles of the day while they load.
class AppMetricSkeleton extends StatelessWidget {
  final String label;
  const AppMetricSkeleton({super.key, required this.label});
  @override
  Widget build(BuildContext context) => Skeleton(
    label: label,
    child: Row(
      children: [
        for (var i = 0; i < 2; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          const Expanded(child: SkeletonCard(lines: 1, height: 108)),
        ],
      ],
    ),
  );
}
