import 'dart:convert';

import 'history/history.dart';
import 'models.dart';
import 'pages/dashboard/layout.dart';
import 'privacy.dart';
import 'storage_preferences.dart';

const int dataBackupVersion = 1;
const String dataBackupFormat = 'comprei-no-topo-backup';

enum DataImportMode { mergeHistory, replacePortfolio, restoreBackup }

enum DataCollection {
  portfolio,
  history,
  preferences,
  layouts,
  privacy,
  feedAndNotices,
  workerCredentials,
}

enum CollectionAction { replace, merge, preserve }

const Set<String> _forbiddenSecretKeys = {
  'workertoken',
  'cnt_privacy_mask_v1',
  'privacy',
  'authorization',
  'bearer',
  'accesstoken',
  'refreshtoken',
  'apikey',
  'secret',
  'password',
};

int _mul32(int a, int b) {
  final lo = (a & 0xFFFF) * b;
  final hi = (((a >>> 16) * b) & 0xFFFF) << 16;
  return (lo + hi) & 0xFFFFFFFF;
}

/// Deterministic 64-bit hex fingerprint using 53-bit-safe 32-bit math.
String contentDigestOf(String input) {
  final bytes = utf8.encode(input);
  var h1 = 0x811c9dc5;
  var h2 = 0x01000193;
  for (var i = 0; i < bytes.length; i++) {
    final b = bytes[i];
    h1 = _mul32(h1 ^ b, 0x01000193);
    h2 =
        (_mul32(h2 ^ ((b + i + 1) & 0xFF), 0x01000193) + (h1 >>> 16)) &
        0xFFFFFFFF;
  }
  final hi = h1.toRadixString(16).padLeft(8, '0');
  final lo = h2.toRadixString(16).padLeft(8, '0');
  return '$hi$lo:${bytes.length}';
}

String encodeVersionedBackup({
  required Snapshot snapshot,
  required Layouts layouts,
  LocalPreferences? preferences,
  String? historyBackupJson,
  DateTime? exportedAt,
}) {
  final payload = <String, Object?>{
    'format': dataBackupFormat,
    'backupVersion': dataBackupVersion,
    'exportedAt': (exportedAt ?? DateTime.now()).toUtc().toIso8601String(),
    'snapshot': snapshot.toJson(),
    if (preferences != null) 'preferences': preferences.toJson(),
    'layouts': jsonDecode(layouts.encode()),
    if (historyBackupJson != null) 'history': jsonDecode(historyBackupJson),
  };
  return const JsonEncoder.withIndent('  ').convert(payload);
}

class DataImportResult {
  final DataImportMode mode;
  final int revision;
  final int addedHistory;
  final int duplicateHistory;
  final int conflictHistory;
  final Map<DataCollection, CollectionAction> policies;
  final String summary;

  DataImportResult({
    required this.mode,
    required this.revision,
    required this.addedHistory,
    required this.duplicateHistory,
    required this.conflictHistory,
    required Map<DataCollection, CollectionAction> policies,
    required this.summary,
  }) : policies = Map.unmodifiable(policies);
}

class DataImportPlan {
  final Map<String, dynamic>? snapshotJson;
  final LocalPreferences? preferences;
  final Layouts? layouts;
  final Preview? historyPreview;
  final String? historyFingerprint;

  const DataImportPlan({
    this.snapshotJson,
    this.preferences,
    this.layouts,
    this.historyPreview,
    this.historyFingerprint,
  });
}

class DataImportPreview {
  final DataImportMode mode;
  final int? schemaVersion;
  final String formatLabel;
  final bool isLegacy;
  final List<String> errors;
  final int duplicates;
  final int conflicts;
  final int addedHistory;
  final int stateRevision;
  final String contentDigest;
  final Map<DataCollection, CollectionAction> policies;
  final String protectedSummary;
  final String _detailedSummary;

  DataImportPreview({
    required this.mode,
    required this.schemaVersion,
    required this.formatLabel,
    required this.isLegacy,
    required List<String> errors,
    required this.duplicates,
    required this.conflicts,
    required this.addedHistory,
    required this.stateRevision,
    required this.contentDigest,
    required Map<DataCollection, CollectionAction> policies,
    required this.protectedSummary,
    required this._detailedSummary,
  }) : errors = List.unmodifiable(errors),
       policies = Map.unmodifiable(policies);

  bool get valid => errors.isEmpty;
  bool get hasConflicts => conflicts > 0;

  String summaryFor(PrivacyGuard guard) => guard.present(
    neutral: neutralSummaryFor(mode, valid: valid),
    financial: () => _detailedSummary,
  );

  static String neutralSummaryFor(DataImportMode mode, {required bool valid}) {
    final modeLabel = switch (mode) {
      DataImportMode.mergeHistory => 'mesclar histórico',
      DataImportMode.replacePortfolio => 'substituir carteira',
      DataImportMode.restoreBackup => 'restaurar backup',
    };
    return valid
        ? 'Prévia protegida pronta · $modeLabel · dados ocultos pela máscara.'
        : 'Prévia protegida com erros · $modeLabel · dados ocultos pela máscara.';
  }
}

final Expando<DataImportPlan> _previewPlans = Expando<DataImportPlan>(
  'cnt_data_import_plan',
);

DataImportPlan? planForPreview(DataImportPreview preview) =>
    _previewPlans[preview];

Map<DataCollection, CollectionAction> defaultPoliciesFor(
  DataImportMode mode, {
  bool restorePreferences = false,
  bool restoreLayouts = false,
  bool mergeHistory = false,
}) => switch (mode) {
  DataImportMode.mergeHistory => const {
    DataCollection.portfolio: CollectionAction.preserve,
    DataCollection.history: CollectionAction.merge,
    DataCollection.preferences: CollectionAction.preserve,
    DataCollection.layouts: CollectionAction.preserve,
    DataCollection.privacy: CollectionAction.preserve,
    DataCollection.feedAndNotices: CollectionAction.preserve,
    DataCollection.workerCredentials: CollectionAction.preserve,
  },
  DataImportMode.replacePortfolio => const {
    DataCollection.portfolio: CollectionAction.replace,
    DataCollection.history: CollectionAction.preserve,
    DataCollection.preferences: CollectionAction.preserve,
    DataCollection.layouts: CollectionAction.preserve,
    DataCollection.privacy: CollectionAction.preserve,
    DataCollection.feedAndNotices: CollectionAction.replace,
    DataCollection.workerCredentials: CollectionAction.preserve,
  },
  DataImportMode.restoreBackup => {
    DataCollection.portfolio: CollectionAction.replace,
    DataCollection.history: mergeHistory
        ? CollectionAction.merge
        : CollectionAction.preserve,
    DataCollection.preferences: restorePreferences
        ? CollectionAction.replace
        : CollectionAction.preserve,
    DataCollection.layouts: restoreLayouts
        ? CollectionAction.replace
        : CollectionAction.preserve,
    DataCollection.privacy: CollectionAction.preserve,
    DataCollection.feedAndNotices: CollectionAction.replace,
    DataCollection.workerCredentials: CollectionAction.preserve,
  },
};

bool _containsForbiddenKey(Object? node) {
  if (node is Map) {
    for (final entry in node.entries) {
      final key = entry.key.toString().toLowerCase();
      if (_forbiddenSecretKeys.contains(key)) return true;
      if (_containsForbiddenKey(entry.value)) return true;
    }
  } else if (node is List) {
    for (final item in node) {
      if (_containsForbiddenKey(item)) return true;
    }
  }
  return false;
}

bool _jsonEqual(Object? a, Object? b) {
  if (a is Map && b is Map) {
    return a.length == b.length &&
        a.keys.every((k) => b.containsKey(k) && _jsonEqual(a[k], b[k]));
  }
  if (a is List && b is List) {
    return a.length == b.length &&
        a.asMap().entries.every((e) => _jsonEqual(e.value, b[e.key]));
  }
  return a == b;
}

({int duplicates, int conflicts}) _inspectTransactionDiffs(
  List<Txn> current,
  Map<String, dynamic> candidateSnapshot,
) {
  final rawTxns = candidateSnapshot['transactions'];
  if (rawTxns is! List) return (duplicates: 0, conflicts: 0);
  var duplicates = 0;
  var conflicts = 0;
  final currentById = {for (final t in current) t.id: t.toJson()};
  final seenIds = <String>{};
  for (final row in rawTxns) {
    if (row is! Map) continue;
    final id = row['id']?.toString() ?? '';
    if (id.isNotEmpty) {
      if (!seenIds.add(id)) {
        conflicts++;
        continue;
      }
      final existing = currentById[id];
      if (existing != null) {
        if (_jsonEqual(existing, row)) {
          duplicates++;
        } else {
          conflicts++;
        }
      }
    }
  }
  return (duplicates: duplicates, conflicts: conflicts);
}

DataImportPreview buildDataImportPreview({
  required String raw,
  required DataImportMode mode,
  required Snapshot currentSnapshot,
  required History history,
  required PrivacyGuard privacy,
  required int stateRevision,
  required Snapshot Function(Map<String, dynamic>) readPortfolio,
}) {
  final digest = contentDigestOf(raw);
  final historyFingerprint = history.ready
      ? contentDigestOf(history.backup())
      : null;
  final errors = <String>[];
  int? schemaVersion;
  var formatLabel = 'Formato inválido';
  var isLegacy = false;
  var duplicates = 0;
  var conflicts = 0;
  var addedHistory = 0;
  var policies = defaultPoliciesFor(mode);

  Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } catch (_) {
    errors.add('JSON inválido.');
  }

  if (decoded != null && decoded is! Map) {
    errors.add('O conteúdo precisa ser um objeto JSON.');
  }

  if (errors.isNotEmpty) {
    return _finalizePreview(
      mode: mode,
      schemaVersion: null,
      formatLabel: formatLabel,
      isLegacy: false,
      errors: errors,
      duplicates: 0,
      conflicts: 0,
      addedHistory: 0,
      stateRevision: stateRevision,
      contentDigest: digest,
      policies: policies,
      privacy: privacy,
      detailedSummary: 'Prévia inválida (${errors.length} erro(s)).',
      plan: null,
    );
  }

  final root = Map<String, dynamic>.from(decoded as Map);

  if (_containsForbiddenKey(root)) {
    errors.add(
      'Arquivo contém credenciais ou chaves locais não permitidas em backup.',
    );
  }
  if (root.containsKey('settings')) {
    errors.add(
      'Envelope interno de armazenamento não é aceito para importação.',
    );
  }

  if (errors.isNotEmpty) {
    return _finalizePreview(
      mode: mode,
      schemaVersion: null,
      formatLabel: formatLabel,
      isLegacy: false,
      errors: errors,
      duplicates: 0,
      conflicts: 0,
      addedHistory: 0,
      stateRevision: stateRevision,
      contentDigest: digest,
      policies: policies,
      privacy: privacy,
      detailedSummary: 'Prévia rejeitada por segurança.',
      plan: null,
    );
  }

  final hasBackupMarker =
      root.containsKey('backupVersion') ||
      root['format'] == dataBackupFormat ||
      root.containsKey('format');

  if (hasBackupMarker) {
    final version = root['backupVersion'];
    final fmt = root['format'];
    if (fmt != dataBackupFormat || version is! int) {
      errors.add('Formato de backup desconhecido.');
    } else if (version != dataBackupVersion) {
      schemaVersion = version;
      errors.add('Versão de backup incompatível.');
    } else {
      schemaVersion = version;
      formatLabel = 'Backup versionado v$version';
    }
  }

  Map<String, dynamic>? snapshotJson;
  Snapshot? validatedSnapshot;
  LocalPreferences? validatedPreferences;
  Layouts? validatedLayouts;
  Preview? historyPreview;

  switch (mode) {
    case DataImportMode.mergeHistory:
      if (!history.ready || history.busy) {
        errors.add('Histórico local indisponível.');
        break;
      }
      String? historyRaw;
      if (hasBackupMarker) {
        if (errors.isEmpty) {
          final block = root['history'];
          if (block is! Map) {
            errors.add('Backup não contém bloco de histórico.');
          } else {
            historyRaw = jsonEncode(block);
          }
        }
      } else {
        if (root['records'] is! List || !root.containsKey('version')) {
          errors.add('Arquivo não contém histórico compatível.');
        } else {
          final version = root['version'];
          schemaVersion = version is int ? version : null;
          if (version != 1) {
            errors.add('Versão de histórico incompatível.');
          } else {
            formatLabel = 'Histórico v1';
            historyRaw = raw;
          }
        }
      }
      if (errors.isEmpty && historyRaw != null) {
        try {
          historyPreview = history.preview(historyRaw);
          addedHistory = historyPreview.add.length;
          duplicates = historyPreview.same.length;
          conflicts = historyPreview.conflict.length;
        } on FormatException catch (e) {
          errors.add(e.message.isEmpty ? 'Histórico inválido.' : e.message);
        } catch (_) {
          errors.add('Histórico inválido.');
        }
      }

    case DataImportMode.replacePortfolio:
      Map<String, dynamic>? candidate;
      if (hasBackupMarker) {
        if (errors.isEmpty) {
          if (root['snapshot'] is! Map) {
            errors.add('Backup sem snapshot de carteira.');
          } else {
            candidate = Map<String, dynamic>.from(root['snapshot'] as Map);
          }
        }
      } else if (root['positions'] is List) {
        final txnVersion = root['txnVersion'];
        if (txnVersion != null && txnVersion != 1 && txnVersion != 2) {
          schemaVersion = txnVersion is int ? txnVersion : null;
          errors.add('Versão de snapshot incompatível.');
        } else {
          isLegacy = txnVersion == null || txnVersion == 1;
          schemaVersion = isLegacy ? 1 : 2;
          formatLabel = isLegacy ? 'Snapshot legado v1' : 'Snapshot v2';
          candidate = root;
        }
      } else {
        errors.add('Arquivo não contém snapshot de carteira válido.');
      }

      if (errors.isEmpty && candidate != null) {
        final diff = _inspectTransactionDiffs(
          currentSnapshot.transactions,
          candidate,
        );
        duplicates = diff.duplicates;
        conflicts = diff.conflicts;
        try {
          validatedSnapshot = readPortfolio(candidate);
          snapshotJson = validatedSnapshot.toJson();
        } on FormatException catch (e) {
          errors.add(e.message.isEmpty ? 'Snapshot inválido.' : e.message);
        } on StateError catch (e) {
          errors.add(e.message);
        } catch (_) {
          errors.add('Snapshot inválido.');
        }
      }

    case DataImportMode.restoreBackup:
      Map<String, dynamic>? candidate;
      var hasPreferences = false;
      var hasLayouts = false;
      var hasHistory = false;

      if (hasBackupMarker) {
        if (errors.isEmpty) {
          if (root['snapshot'] is! Map) {
            errors.add('Backup sem snapshot de carteira.');
          } else {
            candidate = Map<String, dynamic>.from(root['snapshot'] as Map);
          }
          hasPreferences = root['preferences'] != null;
          hasLayouts = root['layouts'] != null;
          hasHistory = root['history'] != null;
        }
      } else if (root['positions'] is List) {
        final txnVersion = root['txnVersion'];
        if (txnVersion != null && txnVersion != 1 && txnVersion != 2) {
          schemaVersion = txnVersion is int ? txnVersion : null;
          errors.add('Versão de snapshot incompatível.');
        } else {
          isLegacy = true;
          schemaVersion = txnVersion == 2 ? 2 : 1;
          formatLabel = txnVersion == 2
              ? 'Snapshot v2 (compatibilidade)'
              : 'Snapshot legado v1';
          candidate = root;
        }
      } else if (root['records'] is List) {
        errors.add('Arquivo de histórico deve usar o modo mesclar histórico.');
      } else {
        errors.add('Arquivo não reconhecido como backup ou snapshot.');
      }

      policies = defaultPoliciesFor(
        mode,
        restorePreferences: hasPreferences,
        restoreLayouts: hasLayouts,
        mergeHistory: hasHistory,
      );

      if (errors.isEmpty && candidate != null) {
        final diff = _inspectTransactionDiffs(
          currentSnapshot.transactions,
          candidate,
        );
        duplicates += diff.duplicates;
        conflicts += diff.conflicts;
        try {
          validatedSnapshot = readPortfolio(candidate);
          snapshotJson = validatedSnapshot.toJson();
        } on FormatException catch (e) {
          errors.add(e.message.isEmpty ? 'Snapshot inválido.' : e.message);
        } on StateError catch (e) {
          errors.add(e.message);
        } catch (_) {
          errors.add('Snapshot inválido.');
        }
      }

      if (errors.isEmpty && hasPreferences) {
        final prefBlock = root['preferences'];
        if (prefBlock is! Map) {
          errors.add('Bloco de preferências inválido.');
        } else {
          try {
            validatedPreferences = LocalPreferences.fromSettings({
              'preferences': prefBlock,
            });
          } catch (_) {
            errors.add('Preferências incompatíveis ou inválidas.');
          }
        }
      }

      if (errors.isEmpty && hasLayouts) {
        final layoutsBlock = root['layouts'];
        if (layoutsBlock is! Map) {
          errors.add('Bloco de layouts inválido.');
        } else {
          try {
            final active = layoutsBlock['active'];
            final decodedLayouts = Layouts.decode(jsonEncode(layoutsBlock));
            if (active is! String || decodedLayouts.active != active) {
              errors.add('Layout ativo desconhecido.');
            } else {
              validatedLayouts = decodedLayouts;
            }
          } catch (_) {
            errors.add('Layouts incompatíveis ou inválidos.');
          }
        }
      }

      if (errors.isEmpty && hasHistory) {
        final historyBlock = root['history'];
        if (!history.ready || history.busy) {
          errors.add('Histórico local indisponível.');
        } else if (historyBlock is! Map) {
          errors.add('Bloco de histórico inválido.');
        } else {
          try {
            historyPreview = history.preview(jsonEncode(historyBlock));
            addedHistory = historyPreview.add.length;
            duplicates += historyPreview.same.length;
            conflicts += historyPreview.conflict.length;
          } on FormatException catch (e) {
            errors.add(e.message.isEmpty ? 'Histórico inválido.' : e.message);
          } catch (_) {
            errors.add('Histórico inválido.');
          }
        }
      }
  }

  final detailedSummary = _buildDetailedSummary(
    mode: mode,
    errors: errors,
    snapshot: validatedSnapshot,
    addedHistory: addedHistory,
    duplicates: duplicates,
    conflicts: conflicts,
    hasPreferences: validatedPreferences != null,
    hasLayouts: validatedLayouts != null,
  );

  final plan = errors.isEmpty
      ? DataImportPlan(
          snapshotJson: snapshotJson,
          preferences: validatedPreferences,
          layouts: validatedLayouts,
          historyPreview: historyPreview,
          historyFingerprint: historyFingerprint,
        )
      : null;

  return _finalizePreview(
    mode: mode,
    schemaVersion: schemaVersion,
    formatLabel: formatLabel,
    isLegacy: isLegacy,
    errors: errors,
    duplicates: duplicates,
    conflicts: conflicts,
    addedHistory: addedHistory,
    stateRevision: stateRevision,
    contentDigest: digest,
    policies: policies,
    privacy: privacy,
    detailedSummary: detailedSummary,
    plan: plan,
  );
}

String _buildDetailedSummary({
  required DataImportMode mode,
  required List<String> errors,
  required Snapshot? snapshot,
  required int addedHistory,
  required int duplicates,
  required int conflicts,
  required bool hasPreferences,
  required bool hasLayouts,
}) {
  if (errors.isNotEmpty) {
    return 'Prévia inválida: ${errors.first}';
  }
  switch (mode) {
    case DataImportMode.mergeHistory:
      return 'Histórico: +$addedHistory novas · $duplicates duplicadas · $conflicts conflitos preservados';
    case DataImportMode.replacePortfolio:
      return '${snapshot!.positions.length} posições · '
          '${snapshot.transactions.length} lançamentos · '
          '${snapshot.dividends.length} proventos';
    case DataImportMode.restoreBackup:
      final parts = <String>[
        '${snapshot!.positions.length} posições',
        '${snapshot.transactions.length} lançamentos',
        if (hasPreferences) 'preferências',
        if (hasLayouts) 'layouts',
        if (addedHistory > 0 || duplicates > 0 || conflicts > 0)
          'histórico (+$addedHistory / $conflicts conflitos)',
      ];
      return parts.join(' · ');
  }
}

DataImportPreview _finalizePreview({
  required DataImportMode mode,
  required int? schemaVersion,
  required String formatLabel,
  required bool isLegacy,
  required List<String> errors,
  required int duplicates,
  required int conflicts,
  required int addedHistory,
  required int stateRevision,
  required String contentDigest,
  required Map<DataCollection, CollectionAction> policies,
  required PrivacyGuard privacy,
  required String detailedSummary,
  required DataImportPlan? plan,
}) {
  final preview = DataImportPreview(
    mode: mode,
    schemaVersion: schemaVersion,
    formatLabel: formatLabel,
    isLegacy: isLegacy,
    errors: errors,
    duplicates: duplicates,
    conflicts: conflicts,
    addedHistory: addedHistory,
    stateRevision: stateRevision,
    contentDigest: contentDigest,
    policies: policies,
    protectedSummary: privacy.present(
      neutral: DataImportPreview.neutralSummaryFor(mode, valid: errors.isEmpty),
      financial: () => detailedSummary,
    ),
    detailedSummary: detailedSummary,
  );
  if (plan != null) _previewPlans[preview] = plan;
  return preview;
}
