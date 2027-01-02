import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';

import '../../core/http/app_dio.dart';
import 'legal_consent_store.dart';
import 'legal_documents.dart';

/// Health-data decision per account, read by the nutrition synchronizer.
abstract final class HealthConsentRegistry {
  static final Map<String, bool> _granted = {};
  static bool granted(String accountId) => _granted[accountId] == true;
  static void set(String accountId, bool value) => _granted[accountId] = value;

  /// Asked when the server refuses health data (see
  /// [LegalController.reconcileHealth]).
  static Future<bool> Function(String accountId)? reconcile;
}

/// Consent state per signed-in account: Terms/Privacy acceptance and the
/// separate health-data decision. Visitors never see the gate (no account,
/// nothing leaves the device). Decisions are kept in memory first, saved on
/// the device when possible and queued for the server, which holds the proof.
class LegalController extends ChangeNotifier {
  /// Tests replace the default device store (flutter_test_config.dart).
  static LegalConsentStore Function() defaultStore =
      SecureLegalConsentStore.new;

  final LegalConsentStore store;
  final LegalTexts texts;
  final Dio? _dio;
  final String Function() locale;
  final DateTime Function() now;
  final Duration serverTimeout;
  LegalController({
    LegalConsentStore? store,
    LegalTexts? texts,
    Dio? dio,
    String Function()? locale,
    DateTime Function()? now,
    this.serverTimeout = const Duration(seconds: 6),
  }) : store = store ?? defaultStore(),
       texts = texts ?? LegalTexts(),
       _dio = dio,
       locale =
           locale ?? (() => PlatformDispatcher.instance.locale.toLanguageTag()),
       now = now ?? DateTime.now;

  Dio get dio => _dio ?? AppDio.instance;

  final Map<String, String> currentSha = {};
  final Map<String, Map<String, dynamic>?> _accepted = {};
  final Map<String, Map<String, dynamic>?> _health = {};
  final Map<String, List<Map<String, dynamic>>> _pendingMemory = {};
  final Set<String> _loading = {};
  bool busy = false;

  Future<void> _ensureSha() async {
    for (final document in legalDocuments) {
      if (currentSha.containsKey(document.id)) continue;
      try {
        currentSha[document.id] = await texts.sha(document);
      } catch (_) {
        // Without the bundled text the acceptance is still recorded by version.
      }
    }
  }

  Future<Map<String, dynamic>?> _read(String key) async {
    try {
      return await store.read(key);
    } catch (_) {
      return null;
    }
  }

  Future<void> _write(String key, Map<String, dynamic>? value) async {
    try {
      await store.write(key, value);
    } catch (_) {
      // Keystore/IO failure must not block the person: memory + server queue.
    }
  }

  /// The signed-in account: a queue is only sent with its owner's session.
  String? _active;
  String? get activeAccount => _active;
  final _flushing = <String, Future<bool>>{};

  bool accountLoaded(String accountId) => _accepted.containsKey(accountId);

  /// Loads local decisions, then recovers missing ones from the server
  /// (reinstall or another phone) and sends anything still queued.
  Future<void> loadAccount(String accountId) async {
    _active = accountId;
    HealthConsentRegistry.reconcile = reconcileHealth;
    if (accountLoaded(accountId) || !_loading.add(accountId)) return;
    try {
      await _ensureSha();
      var accepted = await _read('accepted.$accountId');
      var health = await _read('health.$accountId');
      if (_termsMissing(accepted) || health == null) {
        final remote = await _remote(accountId);
        // The session changed while waiting: nothing of it belongs here.
        if (_active != accountId) return;
        if (_termsMissing(accepted) && remote != null) {
          final fromServer = _termsFromServer(remote);
          if (!_termsMissing(fromServer)) {
            accepted = fromServer;
            await _write('accepted.$accountId', accepted);
          }
        }
        if (health == null && remote?['health_data'] != null) {
          final h = remote!['health_data']!;
          health = {
            'decision': h['decision'],
            'version': h['version'],
            'at': h['clientRecordedAt'],
          };
          await _write('health.$accountId', health);
        }
      }
      final queue = await _queue(accountId);
      // Only one of the two could be saved when the person decided. The dates
      // cannot tell which is newer (clocks change): the withdrawal stands.
      final queued = queue
          .where((item) => item['document'] == 'health_data')
          .lastOrNull;
      if (queued != null && health?['decision'] != queued['decision']) {
        if (health == null || queued['decision'] == 'revoked') {
          health = {
            'decision': queued['decision'],
            'version': queued['version'],
            'at': queued['clientRecordedAt'],
          };
          await _write('health.$accountId', health);
        } else {
          queue.remove(queued);
          await _write('pending.$accountId', {'items': queue});
        }
      }
      _accepted[accountId] = accepted;
      _health[accountId] = health;
      // Only the decision was saved: it goes back to the queue.
      final lost = [
        for (final item in [
          if (accepted?['sent'] == false) ..._termsItems(accepted!),
          if (health?['sent'] == false) _healthItem(health!),
        ])
          if (!queue.any((q) => _same(q, item))) item,
      ];
      if (lost.isNotEmpty) await _enqueue(accountId, lost);
      HealthConsentRegistry.set(accountId, health?['decision'] == 'granted');
    } finally {
      _loading.remove(accountId);
      if (_active == accountId) _accepted.putIfAbsent(accountId, () => null);
      notifyListeners();
    }
    unawaited(flush(accountId));
  }

  static bool _same(Map<String, dynamic> a, Map<String, dynamic> b) => const [
    'document',
    'version',
    'documentSha',
    'decision',
    'clientRecordedAt',
  ].every((key) => a[key] == b[key]);

  /// What goes to the server for a saved acceptance. Without the bundled text
  /// there is no proof to send.
  List<Map<String, dynamic>> _termsItems(Map<String, dynamic> accepted) => [
    for (final d in legalDocuments)
      if (_entry(accepted, d.id) case final entry? when entry['sha'] != null)
        {
          'document': d.id,
          'version': entry['version'],
          'documentSha': entry['sha'],
          'decision': 'accepted',
          'appVersion': entry['appVersion'],
          'locale': entry['locale'],
          'clientRecordedAt': entry['at'],
        },
  ];

  Map<String, dynamic> _healthItem(Map<String, dynamic> health) => {
    'document': 'health_data',
    'version': health['version'],
    'decision': health['decision'],
    'appVersion': health['appVersion'],
    'locale': health['locale'],
    'clientRecordedAt': health['at'],
  };

  Future<Map<String, Map<String, dynamic>>?> _remote(String accountId) async {
    try {
      final response = await dio
          .get(
            '/api/v1/me/legal-consents',
            options: Options(headers: {'X-TrainForge-Account': accountId}),
          )
          .timeout(serverTimeout);
      final items = (response.data as Map)['items'] as List;
      return {
        for (final item in items.cast<Map>())
          item['document'] as String: Map<String, dynamic>.from(item),
      };
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic>? _termsFromServer(
    Map<String, Map<String, dynamic>> remote,
  ) {
    final result = <String, dynamic>{'adultOrGuardian': true};
    for (final d in legalDocuments) {
      final item = remote[d.id];
      if (item == null || item['decision'] != 'accepted') return null;
      result[d.id] = {
        'version': item['version'],
        'sha': item['documentSha'],
        'at': item['clientRecordedAt'],
        'appVersion': item['appVersion'],
        'locale': item['locale'],
      };
    }
    return result;
  }

  Map<String, dynamic>? _entry(Map<String, dynamic>? accepted, String id) =>
      (accepted?[id] as Map?)?.cast<String, dynamic>();

  bool _termsMissing(Map<String, dynamic>? accepted) => legalDocuments.any((d) {
    final entry = _entry(accepted, d.id);
    final sha = currentSha[d.id];
    return entry == null ||
        entry['version'] != d.version ||
        (sha != null && entry['sha'] != sha);
  });

  /// True until this account accepted the current version and exact text.
  bool needsTerms(String accountId) => _termsMissing(_accepted[accountId]);

  /// A previous version was accepted: show the "terms changed" variant.
  bool isUpdate(String accountId) =>
      legalDocuments.any((d) => _entry(_accepted[accountId], d.id) != null);

  String? acceptedAt(String accountId, String id) =>
      _entry(_accepted[accountId], id)?['at'] as String?;
  String? acceptedVersion(String accountId, String id) =>
      _entry(_accepted[accountId], id)?['version'] as String?;

  Future<void> acceptTerms(String accountId) async {
    busy = true;
    notifyListeners();
    try {
      await _ensureSha();
      final at = now().toUtc().toIso8601String();
      final next = <String, dynamic>{'adultOrGuardian': true, 'sent': false};
      for (final d in legalDocuments) {
        next[d.id] = {
          'version': d.version,
          'sha': currentSha[d.id],
          'at': at,
          'appVersion': legalAppVersion,
          'locale': locale(),
        };
      }
      _accepted[accountId] = next;
      await _write('accepted.$accountId', next);
      await _enqueue(accountId, _termsItems(next));
    } finally {
      busy = false;
      notifyListeners();
    }
    unawaited(flush(accountId));
  }

  // ---- Health data (per account) ----

  bool? healthGranted(String accountId) {
    final value = _health[accountId];
    return value == null ? null : value['decision'] == 'granted';
  }

  Future<void> decideHealth(String accountId, {required bool granted}) async {
    final at = now().toUtc().toIso8601String();
    final value = {
      'decision': granted ? 'granted' : 'revoked',
      'version': healthConsentVersion,
      'at': at,
      'appVersion': legalAppVersion,
      'locale': locale(),
      'sent': false,
    };
    _health[accountId] = value;
    HealthConsentRegistry.set(accountId, granted);
    notifyListeners();
    await _write('health.$accountId', value);
    await _enqueue(accountId, [_healthItem(value)]);
    unawaited(flush(accountId));
  }

  /// The server refused health data although this phone allows it. True when
  /// sending again makes sense: the decision had not arrived yet. A withdrawal
  /// made on another phone is adopted here, never undone: only the person can
  /// allow it again.
  Future<bool> reconcileHealth(String accountId) async {
    if ((await _queue(accountId)).any((i) => i['document'] == 'health_data')) {
      return flush(accountId);
    }
    final remote = await _remote(accountId);
    final mine = _health[accountId];
    if (remote == null || _active != accountId) return false;
    final theirs = remote['health_data'];
    if (theirs == null) {
      if (mine?['decision'] != 'granted') return false;
      await _enqueue(accountId, [
        {
          ..._healthItem(mine!),
          'appVersion': mine['appVersion'] ?? legalAppVersion,
          'locale': mine['locale'] ?? locale(),
        },
      ]);
      return flush(accountId);
    }
    if (theirs['decision'] == 'granted') return true;
    final adopted = {
      'decision': theirs['decision'],
      'version': theirs['version'],
      'at': theirs['clientRecordedAt'],
    };
    _health[accountId] = adopted;
    HealthConsentRegistry.set(accountId, false);
    notifyListeners();
    await _write('health.$accountId', adopted);
    return false;
  }

  /// The decisions waiting to be sent: what an earlier run could not send
  /// stays in front.
  Future<List<Map<String, dynamic>>> _queue(String accountId) async {
    final memory = _pendingMemory[accountId];
    if (memory != null) return memory;
    final stored = (await _read('pending.$accountId'))?['items'];
    return _pendingMemory.putIfAbsent(
      accountId,
      () => [
        for (final item in stored is List ? stored : const [])
          if (item is Map) Map<String, dynamic>.from(item),
      ],
    );
  }

  Future<void> _enqueue(
    String accountId,
    List<Map<String, dynamic>> items,
  ) async {
    final queue = await _queue(accountId);
    queue.addAll(items);
    await _write('pending.$accountId', {'items': queue});
  }

  /// The server confirmed [items]: the decisions they came from no longer need
  /// to be sent again if the queue is lost.
  Future<void> _delivered(
    String accountId,
    List<Map<String, dynamic>> items,
  ) async {
    Future<void> mark(
      String key,
      Map<String, Map<String, dynamic>?> decisions,
      List<Map<String, dynamic>> Function(Map<String, dynamic>) toItems,
    ) async {
      final value = decisions[accountId];
      if (value?['sent'] != false ||
          !toItems(value!).every((i) => items.any((s) => _same(s, i)))) {
        return;
      }
      decisions[accountId] = {...value, 'sent': true};
      await _write('$key.$accountId', decisions[accountId]);
    }

    await mark('accepted', _accepted, _termsItems);
    await mark('health', _health, (value) => [_healthItem(value)]);
  }

  /// Sends queued decisions; failures keep them for the next opening. One
  /// send at a time, so an old decision never lands after a newer one, and
  /// never with another account's session.
  Future<bool> flush(String accountId) async {
    while (_flushing[accountId] != null) {
      await _flushing[accountId];
    }
    final task = _flush(accountId);
    _flushing[accountId] = task;
    try {
      return await task;
    } finally {
      _flushing.remove(accountId);
    }
  }

  Future<bool> _flush(String accountId) async {
    try {
      final queue = await _queue(accountId);
      final items = List.of(queue);
      if (items.isEmpty) return true;
      for (var i = 0; i < items.length; i += 3) {
        if (_active != null && _active != accountId) return false;
        await dio.post(
          '/api/v1/me/legal-consents',
          options: Options(headers: {'X-TrainForge-Account': accountId}),
          data: {
            'items': items.sublist(
              i,
              i + 3 > items.length ? items.length : i + 3,
            ),
          },
        );
      }
      // Decisions added while sending stay queued for the next flush.
      queue.removeRange(0, items.length);
      await _write(
        'pending.$accountId',
        queue.isEmpty ? null : {'items': queue},
      );
      await _delivered(accountId, items);
      return true;
    } catch (_) {
      return false;
    }
  }
}

/// Makes the gate's controller reachable from settings inside the product shell.
class LegalScope extends InheritedNotifier<LegalController> {
  const LegalScope({
    super.key,
    required LegalController controller,
    required super.child,
  }) : super(notifier: controller);
  static LegalController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LegalScope>()?.notifier;
}
