import 'package:trainforge/shared/widgets/content_sources_page.dart';
import 'package:trainforge/core/l10n/localized_context.dart';
import 'privacy_feedback.dart';
import 'package:trainforge/shared/widgets/figma_components.dart';
import 'package:trainforge/shared/widgets/app_loading.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trainforge/composition/app_dependency_scope.dart';
import 'privacy_controller.dart';
import 'package:trainforge/shared/widgets/shell_labels.dart';
import '../data/device_data.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/legal/legal_controller.dart';
import 'package:trainforge/features/legal/presentation/legal_labels.dart';
import 'package:trainforge/features/legal/presentation/legal_pages.dart'
    show LegalDocumentLinks, LegalSettingsPage;
import 'package:trainforge/shared/widgets/scoped_route.dart';
import '../domain/privacy.dart';
import 'delete_account_page.dart';

class PrivacyPage extends StatefulWidget {
  final bool authenticated;
  final Future<void> Function()? reauthenticate;
  final Future<void> Function(String)? onDeleted;
  final String? Function()? currentAccountId;
  final PrivacyController? controller;
  const PrivacyPage({
    super.key,
    this.authenticated = false,
    this.reauthenticate,
    this.onDeleted,
    this.currentAccountId,
    this.controller,
  });
  @override
  State<PrivacyPage> createState() => _PrivacyPageState();
}

class _PrivacyPageState extends State<PrivacyPage> {
  late final PrivacyController controller;
  @override
  void initState() {
    super.initState();
    controller =
        widget.controller ??
        PrivacyController(
          AppDependencyScope.read(context).createPrivacyRepository(),
          afterDeletion: widget.onDeleted,
          currentAccountId: widget.currentAccountId,
        );
    controller.loadPolicy();
  }

  @override
  void dispose() {
    if (widget.controller == null) controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final policy = controller.policy, erased = controller.erased;
      final account = widget.authenticated
          ? widget.currentAccountId?.call()
          : null;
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
                title: widget.authenticated
                    ? shellLabel(context, 'myDataTitle')
                    : context.l10n.privacy,
                subtitle: widget.authenticated
                    ? shellLabel(context, 'myDataHint')
                    : context.l10n.privacyUpper,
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
              if (erased != null)
                ErasedNotice(controller: controller)
              else ...[
                if (account != null) ...[
                  DeviceDataCard(
                    accountId: account,
                    currentAccountId: widget.currentAccountId!,
                  ),
                  const SizedBox(height: 12),
                  if (LegalScope.maybeOf(context) case final legal?) ...[
                    _HealthCard(controller: legal, accountId: account),
                    const SizedBox(height: 12),
                    _Go(
                      icon: Icons.verified_user_outlined,
                      title: legalLabel(context, 'legalSettings'),
                      hint: legalLabel(context, 'legalSettingsHint'),
                      onTap: () => pushWithProfile<void>(
                        context,
                        LegalSettingsPage(
                          controller: legal,
                          accountId: account,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
                if (policy == null && !controller.busy) ...[
                  FilledButton(
                    onPressed: controller.loadPolicy,
                    child: Text(context.l10n.retryPolicy),
                  ),
                  const SizedBox(height: 12),
                ],
                if (!widget.authenticated) ...[
                  if (policy != null) ...[
                    _PolicyText(policy),
                    const SizedBox(height: 20),
                    Text(context.l10n.signInPrivacy),
                    const SizedBox(height: 12),
                  ],
                  const LegalDocumentLinks(),
                ] else if (policy != null) ...[
                  FigmaSection(
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: EdgeInsets.zero,
                      shape: const Border(),
                      collapsedShape: const Border(),
                      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                      title: Text(shellLabel(context, 'accountCopyTitle')),
                      subtitle: Text(shellLabel(context, 'accountCopyHint')),
                      children: [_AccountCopy(controller: controller)],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FigmaSection(
                    child: ExpansionTile(
                      key: const Key('policy-details'),
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: EdgeInsets.zero,
                      shape: const Border(),
                      collapsedShape: const Border(),
                      title: Text(shellLabel(context, 'policyDetails')),
                      children: [_PolicyText(policy, bare: true)],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _Go(
                    icon: Icons.delete_outline,
                    danger: true,
                    title: context.l10n.deleteMyAccount,
                    hint: shellLabel(context, 'deleteHint'),
                    onTap: controller.busy
                        ? null
                        : () => pushWithProfile<void>(
                            context,
                            DeleteAccountPage(
                              controller: controller,
                              accountId: account,
                              currentAccountId: widget.currentAccountId,
                              reauthenticate: widget.reauthenticate,
                            ),
                          ),
                  ),
                ],
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ContentSourcesPage(),
                    ),
                  ),
                  icon: const Icon(Icons.info_outline),
                  label: Text(context.l10n.sourcesSettings),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// A row that opens another page.
class _Go extends StatelessWidget {
  final IconData icon;
  final String title, hint;
  final bool danger;
  final VoidCallback? onTap;
  const _Go({
    required this.icon,
    required this.title,
    required this.hint,
    required this.onTap,
    this.danger = false,
  });
  @override
  Widget build(BuildContext context) {
    final color = danger ? context.tf.warningInk : context.tf.primary;
    return Material(
      color: context.tf.surface,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minVerticalPadding: 14,
        leading: Icon(icon, color: color),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: danger ? color : null,
          ),
        ),
        subtitle: Text(hint),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

/// The server's own words about erasure, backups and what it keeps.
class _PolicyText extends StatelessWidget {
  final PrivacyPolicy policy;
  final bool bare;
  const _PolicyText(this.policy, {this.bare = false});
  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.titleMedium;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.l10n.policyOriginalNotice),
        const SizedBox(height: 12),
        Text(policy.accountDeletion),
        const SizedBox(height: 12),
        Text(context.l10n.backupsRecovery, style: title),
        Text(policy.backupRetention),
        Text(policy.restoreRequirement),
        const SizedBox(height: 12),
        Text(context.l10n.erasureMinimum, style: title),
        Text(policy.erasureLedger),
        Text(policy.sessionRetention),
        const SizedBox(height: 12),
        Text(policy.otherServices),
        Text(policy.futureStorage),
        const SizedBox(height: 12),
        Text(context.l10n.externalCopiesNotice),
      ],
    );
    return bare ? text : FigmaSection(child: text);
  }
}

/// Health data in the account: on or off, and what each one means.
class _HealthCard extends StatelessWidget {
  final LegalController controller;
  final String accountId;
  const _HealthCard({required this.controller, required this.accountId});

  Future<void> change(BuildContext context, bool value) async {
    if (!value) {
      final off = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(shellLabel(context, 'healthOffTitle')),
          content: Text(shellLabel(context, 'healthOffBody')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(shellLabel(context, 'healthOffConfirm')),
            ),
          ],
        ),
      );
      if (off != true) return;
    }
    await controller.decideHealth(accountId, granted: value);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final on = controller.healthGranted(accountId) == true;
      return FigmaSection(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: on,
              onChanged: (v) => change(context, v),
              title: Text(
                shellLabel(context, 'healthTitle'),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            Text(shellLabel(context, on ? 'healthOn' : 'healthOff')),
            Text(
              shellLabel(context, 'healthPhoneOnly'),
              style: TextStyle(color: context.tf.muted),
            ),
          ],
        ),
      );
    },
  );
}

/// What the account holds on the server, one section and page at a time.
class _AccountCopy extends StatelessWidget {
  final PrivacyController controller;
  const _AccountCopy({required this.controller});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final export = controller.exportPage;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.l10n.exportPageNotice),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: controller.section,
            itemHeight: null,
            isExpanded: true,
            decoration: InputDecoration(labelText: context.l10n.dataSection),
            items: [
              for (final s in controller.policy!.sections)
                DropdownMenuItem(
                  value: s,
                  child: Text(sectionLabel(context, s)),
                ),
            ],
            onChanged: controller.busy
                ? null
                : (s) {
                    if (s != null) controller.loadExport(section: s);
                  },
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: controller.busy ? null : () => controller.loadExport(),
            child: Text(context.l10n.viewSection),
          ),
          if (export != null) ...[
            Text(export.notice),
            Text(context.l10n.currentPageOnly),
            if (export.items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(context.l10n.noSectionRecords),
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(export.previewText),
                ),
              ),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: controller.busy
                      ? null
                      : () async {
                          await Clipboard.setData(
                            ClipboardData(text: export.jsonText),
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(context.l10n.pageCopied)),
                          );
                        },
                  child: Text(context.l10n.copyJsonPage),
                ),
                if (export.cursor != null)
                  OutlinedButton(
                    onPressed: controller.busy
                        ? null
                        : () => controller.loadExport(next: true),
                    child: Text(context.l10n.nextPage),
                  ),
              ],
            ),
          ],
        ],
      );
    },
  );
}

String sectionLabel(BuildContext context, String section) => switch (section) {
  'account' => context.l10n.privacySectionAccount,
  'trainingConfigurations' => context.l10n.privacySectionTrainingConfigurations,
  'sessions' => context.l10n.privacySectionSessions,
  'enrollments' => context.l10n.privacySectionEnrollments,
  'occurrences' => context.l10n.privacySectionSchedule,
  'activitySessions' => context.l10n.privacySectionActivities,
  'activityEvents' => context.l10n.privacySectionEvents,
  'foods' => context.l10n.privacySectionFoods,
  'foodEntries' => context.l10n.privacySectionIntakes,
  'meals' => context.l10n.privacySectionMeals,
  'mealItems' => context.l10n.privacySectionMealItems,
  'mealVersions' => context.l10n.privacySectionMealVersions,
  _ => section,
};

/// What is only on this phone (weight, measurements, dish photos) and the
/// diary, saved as one file where the person chooses. Works offline.
class DeviceDataCard extends StatefulWidget {
  final String accountId;
  final String? Function() currentAccountId;
  const DeviceDataCard({
    super.key,
    required this.accountId,
    required this.currentAccountId,
  });
  @override
  State<DeviceDataCard> createState() => _DeviceDataCardState();
}

class _DeviceDataCardState extends State<DeviceDataCard> {
  bool busy = false;

  Future<void> save() async {
    setState(() => busy = true);
    var message = 'deviceDataSaved';
    try {
      final bytes = await packDeviceData(widget.accountId);
      // Packed for an account that is no longer the one signed in.
      if (widget.currentAccountId() != widget.accountId) {
        throw StateError('Account changed');
      }
      final saved = await FilePicker.saveFile(
        fileName: 'trainforge-meus-dados.zip',
        mimeType: 'application/zip',
        bytes: bytes,
      );
      if (saved == null) message = '';
    } catch (_) {
      message = 'deviceDataFailed';
    }
    if (!mounted) return;
    setState(() => busy = false);
    if (message.isEmpty) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(shellLabel(context, message))));
  }

  @override
  Widget build(BuildContext context) => FigmaSection(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(
          shellLabel(context, 'deviceDataTitle'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(shellLabel(context, 'deviceDataBody')),
        FilledButton.icon(
          onPressed: busy ? null : save,
          icon: const Icon(Icons.download_outlined),
          label: Text(shellLabel(context, 'deviceDataSave')),
        ),
      ],
    ),
  );
}
