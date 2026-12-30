import 'package:flutter/material.dart';
import 'package:trainforge/core/l10n/localized_context.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/shared/widgets/app_loading.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';

import '../data/device_data.dart';
import 'privacy_controller.dart';
import 'privacy_feedback.dart';
import 'privacy_page.dart' show DeviceDataCard;

/// "Apagar minha conta": what disappears, a copy first, Google again and a
/// last question. The server still demands a recent sign-in and its own
/// single-use authorization.
class DeleteAccountPage extends StatefulWidget {
  final PrivacyController controller;
  final String? accountId;
  final String? Function()? currentAccountId;
  final Future<void> Function()? reauthenticate;
  const DeleteAccountPage({
    super.key,
    required this.controller,
    required this.accountId,
    required this.currentAccountId,
    required this.reauthenticate,
  });
  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  DeviceCounts? counts;
  PrivacyController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    final id = widget.accountId;
    if (id == null) return;
    countDeviceData(id).then((value) {
      if (mounted) setState(() => counts = value);
    });
  }

  Future<void> delete() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(shellLabel(context, 'deleteLast')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(shellLabel(context, 'deleteNow')),
          ),
        ],
      ),
    );
    if (sure == true && mounted) await controller.deleteAccount();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      String l(String k) => shellLabel(context, k);
      final n = counts, account = widget.accountId;
      final title = Theme.of(context).textTheme.titleMedium;
      String count(String key, int? value) => value == null
          ? '${l(key).replaceAll('{n} ', '')}: ${l('deleteUnknown')}'
          : l(key).replaceAll('{n}', '$value');
      // Without a way to ask Google here, the server still asks for it.
      final confirmed = controller.confirmed || widget.reauthenticate == null;
      return PopScope(
        canPop: !controller.busy,
        child: FigmaRouteFrame(
          floating: true,
          body: ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              FigmaRouteFrame.floatingTop,
              20,
              24 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              FigmaPageHeading(
                title: context.l10n.deleteMyAccount,
                subtitle: '',
              ),
              if (controller.busy)
                AppProgress(label: context.l10n.processingData),
              if (controller.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      localizedPrivacyFeedback(context, controller.error!),
                    ),
                  ),
                ),
              if (controller.erased != null)
                ErasedNotice(controller: controller)
              else ...[
                if (n != null) ...[
                  Text(l('deleteWhat'), style: title),
                  const SizedBox(height: 8),
                  for (final (icon, text) in [
                    (Icons.restaurant, count('deleteMeals', n.foodRecords)),
                    (Icons.fitness_center, count('deleteWorkouts', n.workouts)),
                    (
                      Icons.monitor_weight_outlined,
                      n.weighIns == null
                          ? '${l('deleteWeights').replaceAll(RegExp(r'\{[nm]\} '), '')}: ${l('deleteUnknown')}'
                          : l('deleteWeights')
                                .replaceAll('{n}', '${n.weighIns}')
                                .replaceAll('{m}', '${n.measures}'),
                    ),
                    (Icons.photo_outlined, count('deletePhotos', n.photos)),
                    (Icons.person_outline, l('deleteAccountRow')),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        spacing: 12,
                        children: [
                          Icon(icon, color: context.tf.primary),
                          Expanded(child: Text(text)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                ],
                Text(l('deleteNotice')),
                const SizedBox(height: 12),
                if (account != null && widget.currentAccountId != null) ...[
                  Text(l('deleteCopyFirst'), style: title),
                  const SizedBox(height: 8),
                  DeviceDataCard(
                    accountId: account,
                    currentAccountId: widget.currentAccountId!,
                  ),
                  const SizedBox(height: 16),
                ],
                if (widget.reauthenticate != null) ...[
                  Text(l('deleteConfirmYou'), style: title),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: controller.busy
                        ? null
                        : () =>
                              controller.confirmAccount(widget.reauthenticate!),
                    icon: Icon(
                      controller.confirmed ? Icons.check : Icons.login,
                    ),
                    label: Text(
                      controller.confirmed
                          ? l('deleteConfirmed')
                          : context.l10n.confirmGoogleAgain,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                FilledButton.icon(
                  key: const Key('delete-everything'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 54),
                    backgroundColor: Theme.of(context).colorScheme.error,
                    foregroundColor: Theme.of(context).colorScheme.onError,
                  ),
                  onPressed: controller.busy || !confirmed ? null : delete,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l('deleteNow')),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// The account is gone from the server; the phone may still have something.
class ErasedNotice extends StatelessWidget {
  final PrivacyController controller;
  const ErasedNotice({super.key, required this.controller});
  @override
  Widget build(BuildContext context) {
    final erased = controller.erased!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.l10n.accountDeleted,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        Text(erased.backupNotice),
        Text(context.l10n.googleAccountKept),
        const SizedBox(height: 12),
        if (erased.cleanupPending) ...[
          Text(context.l10n.erasureLocalPending),
          FilledButton(
            onPressed: controller.busy ? null : controller.finishCleanup,
            child: Text(context.l10n.finishLocalCleanup),
          ),
        ] else
          FilledButton(
            onPressed: controller.busy
                ? null
                : () => Navigator.maybePop(context),
            child: Text(context.l10n.finish),
          ),
      ],
    );
  }
}
