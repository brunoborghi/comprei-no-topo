import 'dart:convert';

import 'package:comprei_no_topo/history/history.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/pages/dashboard/layout.dart';
import 'package:comprei_no_topo/privacy_export.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryPicker extends FilePickerPlatform {
  final files = <String, Uint8List>{};
  bool reject = false;

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileSaving,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    if (reject) throw StateError('disk');
    files[fileName] = bytes;
    return Uri.file(fileName);
  }
}

Snapshot _portfolio({String ticker = 'ALFA', double balance = 1000}) =>
    Snapshot.fromJson({
      'portfolio': {
        'name': 'Carteira Sintética',
        'targetPatrimony': 50000,
        'targetMonthlyDividends': 500,
        'monthlyContribution': 1000,
      },
      'positions': [
        {'ticker': ticker, 'assetClass': 'renda_fixa', 'balance': balance},
      ],
    });

Future<
  ({History history, String? Function() readDisk, void Function(bool) setFail})
>
_makeHistory() async {
  String? disk;
  var fail = false;
  final history = History(
    read: () async => disk,
    write: (old, data) async {
      if (fail || disk != old) throw StateError('history-write-error');
      disk = data;
    },
    capacity: (_) async => false,
  );
  await history.load();
  return (history: history, readDisk: () => disk, setFail: (v) => fail = v);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('prévia sem mutação, resumo protegido e cancelamento', () async {
    final h = await _makeHistory();
    await h.history.capture(
      _portfolio(ticker: 'SENTINELA', balance: 7777),
      DateTime(2026, 2, 1, 10),
    );
    var writes = 0;
    final state = AppState.preview(
      _portfolio(ticker: 'SENTINELA', balance: 7777),
      localHistory: h.history,
      transactionWriter: (_) async => writes++,
      layoutsWriter: (_) async => writes++,
    )..workerToken = 'segredo-local';

    final beforeSnap = state.exportJson();
    final beforeRev = state.dataRevision;
    final candidate = jsonEncode(
      _portfolio(ticker: 'BETA', balance: 2500).toJson(),
    );

    final maskedPreview = state.previewDataImport(
      candidate,
      DataImportMode.replacePortfolio,
    );
    expect(maskedPreview.valid, isTrue);
    expect(maskedPreview.schemaVersion, 2);
    expect(maskedPreview.isLegacy, isFalse);
    expect(maskedPreview.protectedSummary, isNot(contains('BETA')));
    expect(maskedPreview.protectedSummary, isNot(contains('2500')));
    expect(maskedPreview.protectedSummary, isNot(contains('1 posições')));
    expect(maskedPreview.protectedSummary, contains('máscara'));
    expect(state.exportJson(), beforeSnap);
    expect(state.dataRevision, beforeRev);
    expect(writes, 0);

    // Cancelamento (confirmed: false) e digest divergente não mutam nada.
    await expectLater(
      state.commitDataImport(maskedPreview, confirmed: false),
      throwsStateError,
    );
    await expectLater(
      state.commitDataImport(
        maskedPreview,
        confirmed: true,
        expectedDigest: 'digest-errado',
      ),
      throwsStateError,
    );
    expect(state.exportJson(), beforeSnap);
    expect(state.dataRevision, beforeRev);
    expect(writes, 0);

    // Com máscara desligada, summaryFor exibe contagens estruturais sem segredos.
    await state.setMasked(false);
    final openSummary = maskedPreview.summaryFor(state.privacy);
    expect(openSummary, contains('1 posições'));
    expect(openSummary, isNot(contains('segredo-local')));
    expect(openSummary, isNot(contains('2500')));
  });

  test('rejeita versões inválidas, envelope interno e credenciais', () async {
    final h = await _makeHistory();
    final state = AppState.preview(_portfolio(), localHistory: h.history);

    final invalidCases = <(String, DataImportMode, String)>[
      ('{', DataImportMode.replacePortfolio, 'JSON inválido'),
      ('[]', DataImportMode.restoreBackup, 'objeto JSON'),
      (
        jsonEncode({
          'format': dataBackupFormat,
          'backupVersion': 99,
          'snapshot': _portfolio().toJson(),
        }),
        DataImportMode.restoreBackup,
        'Versão de backup incompatível',
      ),
      (
        jsonEncode({..._portfolio().toJson(), 'txnVersion': 99}),
        DataImportMode.replacePortfolio,
        'Versão de snapshot incompatível',
      ),
      (
        jsonEncode({'version': 2, 'records': []}),
        DataImportMode.mergeHistory,
        'Versão de histórico incompatível',
      ),
      (
        jsonEncode({
          'format': dataBackupFormat,
          'backupVersion': 1,
          'snapshot': _portfolio().toJson(),
          'preferences': {'version': 99},
        }),
        DataImportMode.restoreBackup,
        'Preferências incompatíveis',
      ),
      (
        jsonEncode({
          'format': dataBackupFormat,
          'backupVersion': 1,
          'snapshot': _portfolio().toJson(),
          'layouts': {'version': 99, 'active': 'Executivo', 'custom': {}},
        }),
        DataImportMode.restoreBackup,
        'Layouts incompatíveis',
      ),
      (
        jsonEncode({
          'format': dataBackupFormat,
          'backupVersion': 1,
          'snapshot': _portfolio().toJson(),
          'workerToken': 'tok-vazado',
        }),
        DataImportMode.restoreBackup,
        'credenciais',
      ),
      (
        jsonEncode({
          'version': 1,
          'settings': {'theme': 'dark'},
          'snapshot': _portfolio().toJson(),
        }),
        DataImportMode.restoreBackup,
        'Envelope interno',
      ),
    ];

    for (final (raw, mode, expectedError) in invalidCases) {
      final preview = state.previewDataImport(raw, mode);
      expect(preview.valid, isFalse, reason: expectedError);
      expect(preview.errors.join(' '), contains(expectedError));
      await expectLater(
        state.commitDataImport(preview, confirmed: true),
        throwsStateError,
      );
    }
  });

  test('revisão obsoleta e reutilização de prévia são bloqueadas', () async {
    final h = await _makeHistory();
    final state = AppState.preview(_portfolio(), localHistory: h.history);
    final raw = jsonEncode(_portfolio(ticker: 'GAMA', balance: 500).toJson());

    final preview = state.previewDataImport(
      raw,
      DataImportMode.replacePortfolio,
    );
    expect(preview.valid, isTrue);

    // Mutação posterior invalida a revisão da prévia.
    await state.updatePreferences((p) => p.copyWith(density: Density.compact));
    await expectLater(
      state.commitDataImport(preview, confirmed: true),
      throwsStateError,
    );
    expect(state.s.positions.single.ticker, 'ALFA');

    // Nova prévia na revisão atual aplica uma vez e bloqueia reenvio.
    final fresh = state.previewDataImport(raw, DataImportMode.replacePortfolio);
    final res = await state.commitDataImport(
      fresh,
      confirmed: true,
      expectedDigest: fresh.contentDigest,
    );
    expect(res.mode, DataImportMode.replacePortfolio);
    expect(state.s.positions.single.ticker, 'GAMA');
    await expectLater(
      state.commitDataImport(fresh, confirmed: true),
      throwsStateError,
    );
  });

  test('mergeHistory detecta duplicatas e conflitos preservando carteira e preferências', () async {
    final h = await _makeHistory();
    final now = DateTime(2026, 3, 1, 12);
    await h.history.capture(_portfolio(ticker: 'ALFA', balance: 100), now);
    final first = h.history.records.single;

    final state = AppState.preview(
      _portfolio(ticker: 'ALFA', balance: 100),
      localHistory: h.history,
    )..workerToken = 'tok-keep';
    await state.updatePreferences(
      (p) => p.copyWith(benchmark: ReferenceIndex.cdi),
    );

    final conflicting = first.toJson()..['zone'] = 'CONFLICT_ZONE';
    final duplicate = first.toJson();
    final added = first.toJson()..['id'] = 'obs-nova-01';
    final rawHistory = jsonEncode({
      'version': 1,
      'records': [conflicting, added],
    });

    final preview = state.previewDataImport(
      rawHistory,
      DataImportMode.mergeHistory,
    );
    expect(preview.valid, isTrue);
    expect(preview.addedHistory, 1);
    expect(preview.conflicts, 1);
    expect(preview.duplicates, 0);
    expect(preview.policies[DataCollection.history], CollectionAction.merge);
    expect(
      preview.policies[DataCollection.portfolio],
      CollectionAction.preserve,
    );
    expect(
      preview.policies[DataCollection.preferences],
      CollectionAction.preserve,
    );
    expect(preview.policies[DataCollection.privacy], CollectionAction.preserve);

    final result = await state.commitDataImport(preview, confirmed: true);
    expect(result.addedHistory, 1);
    expect(result.conflictHistory, 1);
    expect(h.history.records, hasLength(2));
    // Conflito preservou o registro original local.
    expect(
      h.history.records.firstWhere((r) => r.id == first.id).zone,
      first.zone,
    );
    expect(state.s.positions.single.ticker, 'ALFA');
    expect(state.preferences.local.benchmark, ReferenceIndex.cdi);
    expect(state.workerToken, 'tok-keep');

    // Prévia com duplicata exata relata duplicate = 1 e conflict = 0.
    final dupPreview = state.previewDataImport(
      jsonEncode({
        'version': 1,
        'records': [duplicate],
      }),
      DataImportMode.mergeHistory,
    );
    expect(dupPreview.duplicates, 1);
    expect(dupPreview.conflicts, 0);
    expect(dupPreview.addedHistory, 0);
  });

  test('replacePortfolio com legado v1 preserva preferências, layouts, histórico e privacidade', () async {
    final h = await _makeHistory();
    await h.history.capture(
      _portfolio(ticker: 'ALFA', balance: 100),
      DateTime(2026, 3, 2, 12),
    );
    final state = AppState.preview(
      _portfolio(ticker: 'ALFA', balance: 100),
      localHistory: h.history,
    )..workerToken = 'segredo-preservado';
    await state.updatePreferences(
      (p) => p.copyWith(theme: ThemeMode.light, income: IncomeBasis.gross),
    );
    await state.setLayouts(const Layouts().save('MeuPainel', {Tile.nav: true}));

    final legacyV1 = jsonEncode({
      'positions': [
        {
          'ticker': 'LEG11',
          'assetClass': 'fiis',
          'quantity': 10,
          'currentPrice': 100,
        },
      ],
      'transactions': [
        {'type': 'compra', 'ticker': 'LEG11', 'assetClass': 'fiis'},
      ],
    });

    final preview = state.previewDataImport(
      legacyV1,
      DataImportMode.replacePortfolio,
    );
    expect(preview.valid, isTrue);
    expect(preview.isLegacy, isTrue);
    expect(preview.schemaVersion, 1);
    expect(
      preview.policies[DataCollection.portfolio],
      CollectionAction.replace,
    );
    expect(preview.policies[DataCollection.history], CollectionAction.preserve);
    expect(
      preview.policies[DataCollection.preferences],
      CollectionAction.preserve,
    );
    expect(preview.policies[DataCollection.layouts], CollectionAction.preserve);
    expect(preview.policies[DataCollection.privacy], CollectionAction.preserve);

    await state.commitDataImport(preview, confirmed: true);
    expect(state.s.positions.single.ticker, 'LEG11');
    expect(state.s.transactions.single.legacy, isTrue);
    expect(state.preferences.local.theme, ThemeMode.light);
    expect(state.preferences.local.income, IncomeBasis.gross);
    expect(state.preferences.layouts.active, 'MeuPainel');
    expect(h.history.records, hasLength(1));
    expect(state.privacy.masked, isTrue);
    expect(state.workerToken, 'segredo-preservado');
  });

  test('roundtrip de backup versionado sem segredos restaura carteira, preferências, layouts e histórico', () async {
    final sourceHistory = await _makeHistory();
    await sourceHistory.history.capture(
      _portfolio(ticker: 'ORIG', balance: 4200),
      DateTime(2026, 4, 1, 9),
    );
    final source = AppState.preview(
      _portfolio(ticker: 'ORIG', balance: 4200),
      localHistory: sourceHistory.history,
    )..workerToken = 'segredo-que-nao-sai';
    await source.updatePreferences(
      (p) => p.copyWith(
        theme: ThemeMode.light,
        density: Density.compact,
        benchmark: ReferenceIndex.ifix,
        window: AnalysisWindow.semester,
        income: IncomeBasis.gross,
        matrix: MatrixScale.row,
        reduceMotion: true,
        textScale: 1.25,
      ),
    );
    await source.setLayouts(
      const Layouts().save('RendaCustom', {Tile.income: true, Tile.nav: false}),
    );
    await source.setMasked(false);

    final backupRaw = source.exportBackupJson(
      exportedAt: DateTime.utc(2026, 4, 2),
    );
    expect(backupRaw, isNot(contains('segredo-que-nao-sai')));
    expect(backupRaw, isNot(contains('workerToken')));
    expect(backupRaw, isNot(contains('cnt_privacy_mask_v1')));
    expect(backupRaw, isNot(contains('"notices"')));
    expect(backupRaw, isNot(contains('"settings"')));

    final targetHistory = await _makeHistory();
    String? writtenState;
    Layouts? writtenLayouts;
    final target = AppState.preview(
      _portfolio(ticker: 'DEST', balance: 10),
      localHistory: targetHistory.history,
      settings: {
        'theme': 'dark',
        'preferences': {'version': 99},
      },
      transactionWriter: (raw) async => writtenState = raw,
      layoutsWriter: (layouts) async => writtenLayouts = layouts,
    )..workerToken = 'token-local-destino';

    expect(target.canEditPreferences, isFalse);
    expect(target.privacy.masked, isTrue);

    final preview = target.previewDataImport(
      backupRaw,
      DataImportMode.restoreBackup,
    );
    expect(preview.valid, isTrue);
    expect(preview.schemaVersion, dataBackupVersion);
    expect(preview.isLegacy, isFalse);
    expect(preview.addedHistory, 1);
    expect(
      preview.policies[DataCollection.portfolio],
      CollectionAction.replace,
    );
    expect(
      preview.policies[DataCollection.preferences],
      CollectionAction.replace,
    );
    expect(preview.policies[DataCollection.layouts], CollectionAction.replace);
    expect(preview.policies[DataCollection.history], CollectionAction.merge);
    expect(preview.policies[DataCollection.privacy], CollectionAction.preserve);
    expect(
      preview.policies[DataCollection.workerCredentials],
      CollectionAction.preserve,
    );

    await target.commitDataImport(preview, confirmed: true);
    expect(target.s.positions.single.ticker, 'ORIG');
    expect(target.total, 4200);
    expect(target.canEditPreferences, isTrue);
    expect(
      target.preferences.local.toJson(),
      source.preferences.local.toJson(),
    );
    expect(target.preferences.layouts.active, 'RendaCustom');
    expect(target.preferences.layouts.current, {
      Tile.income: true,
      Tile.nav: false,
    });
    expect(targetHistory.history.records, hasLength(1));
    // Privacidade e credencial local permanecem intocadas.
    expect(target.privacy.masked, isTrue);
    expect(target.workerToken, 'token-local-destino');
    expect(writtenState, isNotNull);
    expect(writtenLayouts?.active, 'RendaCustom');
  });

  test('falha de escrita executa rollback sequencial sem corromper estado ou disco', () async {
    final srcH = await _makeHistory();
    await srcH.history.capture(
      _portfolio(ticker: 'NOVO', balance: 900),
      DateTime(2026, 5, 1, 9),
    );
    final src = AppState.preview(
      _portfolio(ticker: 'NOVO', balance: 900),
      localHistory: srcH.history,
    );
    await src.updatePreferences((p) => p.copyWith(theme: ThemeMode.light));
    await src.setLayouts(
      const Layouts().save('LayoutNovo', {Tile.events: true}),
    );
    final backupRaw = src.exportBackupJson();

    // Cenário 1: falha ao gravar layouts -> rollback do estado principal.
    final h1 = await _makeHistory();
    final events = <String>[];
    String? diskState = 'estado-inicial';
    var activeWrites = 0;
    var maxConcurrentWrites = 0;

    Future<T> track<T>(String label, Future<T> Function() run) async {
      activeWrites++;
      if (activeWrites > maxConcurrentWrites) {
        maxConcurrentWrites = activeWrites;
      }
      events.add(label);
      try {
        return await run();
      } finally {
        activeWrites--;
      }
    }

    var failLayouts = true;
    final st1 = AppState.preview(
      _portfolio(ticker: 'ATUAL', balance: 300),
      localHistory: h1.history,
      transactionWriter: (raw) => track('state', () async {
        diskState = raw;
      }),
      layoutsWriter: (l) => track('layouts', () async {
        if (failLayouts) throw StateError('layouts-disk-error');
      }),
    );
    final beforeJson = st1.exportJson();
    final beforeRev = st1.dataRevision;
    final p1 = st1.previewDataImport(backupRaw, DataImportMode.restoreBackup);

    await expectLater(
      st1.commitDataImport(p1, confirmed: true),
      throwsStateError,
    );
    expect(maxConcurrentWrites, 1);
    expect(events, ['state', 'layouts', 'state']);
    expect(st1.exportJson(), beforeJson);
    expect(st1.dataRevision, beforeRev);
    expect(st1.preferences.local.theme, ThemeMode.dark);
    expect(st1.preferences.layouts.active, 'Executivo');
    expect(h1.history.records, isEmpty);
    final rolledBack = jsonDecode(diskState!) as Map<String, dynamic>;
    expect(rolledBack['snapshot']['positions'][0]['ticker'], 'ATUAL');

    // Cenário 2: falha ao gravar histórico -> rollback de layouts e estado principal.
    final h2 = await _makeHistory();
    h2.setFail(true);
    final events2 = <String>[];
    String? diskState2;
    Layouts? diskLayouts2;
    final st2 = AppState.preview(
      _portfolio(ticker: 'ATUAL2', balance: 400),
      localHistory: h2.history,
      transactionWriter: (raw) async {
        events2.add('state');
        diskState2 = raw;
      },
      layoutsWriter: (l) async {
        events2.add('layouts:${l.active}');
        diskLayouts2 = l;
      },
    );
    final p2 = st2.previewDataImport(backupRaw, DataImportMode.restoreBackup);
    await expectLater(
      st2.commitDataImport(p2, confirmed: true),
      throwsStateError,
    );
    expect(events2, [
      'state',
      'layouts:LayoutNovo',
      'layouts:Executivo',
      'state',
    ]);
    expect(st2.s.positions.single.ticker, 'ATUAL2');
    expect(st2.preferences.layouts.active, 'Executivo');
    expect(diskLayouts2?.active, 'Executivo');
    expect(
      (jsonDecode(diskState2!) as Map)['snapshot']['positions'][0]['ticker'],
      'ATUAL2',
    );
    expect(h2.history.records, isEmpty);
  });

  testWidgets(
    'exportação de backup versionado exige consentimento em arquivo e clipboard',
    (tester) async {
      final h = await _makeHistory();
      final state = AppState.preview(
        _portfolio(ticker: 'SENTINELA', balance: 9999),
        localHistory: h.history,
      )..workerToken = 'segredo-export';

      final oldPicker = FilePickerPlatform.instance;
      final picker = _MemoryPicker();
      FilePickerPlatform.instance = picker;
      addTearDown(() => FilePickerPlatform.instance = oldPicker);

      final clipboardWrites = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboardWrites.add(call.arguments['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => Column(
                  children: [
                    TextButton(
                      onPressed: () => disclose(context, Disclosure.backup),
                      child: const Text('ExportarBackup'),
                    ),
                    TextButton(
                      onPressed: () => disclose(context, Disclosure.copyBackup),
                      child: const Text('CopiarBackup'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      Future<void> tap(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      // Cancelar arquivo -> nada gravado.
      await tap('ExportarBackup');
      await tap('Cancelar');
      expect(picker.files, isEmpty);

      // Confirmar arquivo -> grava backup versionado sem segredo, mantém máscara ativa.
      await tap('ExportarBackup');
      await tap('Confirmar dados reais');
      expect(picker.files, hasLength(1));
      final savedText = utf8.decode(picker.files.values.single);
      expect(savedText, contains(dataBackupFormat));
      expect(savedText, isNot(contains('segredo-export')));
      expect(state.privacy.masked, isTrue);

      // Falha ao salvar arquivo -> pede consentimento separado para clipboard.
      picker.reject = true;
      await tap('ExportarBackup');
      await tap('Confirmar dados reais');
      expect(find.text(Disclosure.copyBackup.label), findsOneWidget);
      await tap('Cancelar');
      expect(clipboardWrites, isEmpty);

      // Copiar backup direto -> exige consentimento e mantém máscara ativa.
      await tap('CopiarBackup');
      await tap('Cancelar');
      expect(clipboardWrites, isEmpty);

      await tap('CopiarBackup');
      await tap('Confirmar dados reais');
      expect(clipboardWrites, hasLength(1));
      expect(clipboardWrites.single, contains(dataBackupFormat));
      expect(clipboardWrites.single, isNot(contains('segredo-export')));
      expect(state.privacy.masked, isTrue);
    },
  );

  test('captura no histórico invalida mergeHistory e falha em replacePortfolio não publica rascunho', () async {
    final h = await _makeHistory();
    await h.history.capture(
      _portfolio(ticker: 'ALFA', balance: 100),
      DateTime(2026, 6, 1, 9),
    );
    final seed = h.history.records.single;
    var failState = false;
    final state = AppState.preview(
      _portfolio(ticker: 'ALFA', balance: 100),
      localHistory: h.history,
      transactionWriter: (_) async {
        if (failState) throw StateError('state-disk-full');
      },
    );
    await state.createTransaction(
      const Txn(
        id: 'tx-1',
        date: '2026-06-01',
        type: 'aporte',
        totalAmount: 50,
      ),
    );

    final incomingHistory = jsonEncode({
      'version': 1,
      'records': [seed.toJson()..['id'] = 'obs-extra'],
    });
    final mergePreview = state.previewDataImport(
      incomingHistory,
      DataImportMode.mergeHistory,
    );
    expect(mergePreview.valid, isTrue);

    // Nova captura altera o histórico local e invalida a prévia pendente.
    await h.history.capture(
      _portfolio(ticker: 'ALFA', balance: 200),
      DateTime(2026, 6, 2, 9),
      manual: true,
    );
    await expectLater(
      state.commitDataImport(mergePreview, confirmed: true),
      throwsStateError,
    );

    // Conflito de ID em transação e falha de escrita em replacePortfolio.
    final candidateMap = state.s.toJson();
    (candidateMap['transactions'] as List)[0]['totalAmount'] = 99;
    final replacePreview = state.previewDataImport(
      jsonEncode(candidateMap),
      DataImportMode.replacePortfolio,
    );
    expect(replacePreview.valid, isTrue);
    expect(replacePreview.conflicts, 1);

    failState = true;
    final beforeJson = state.exportJson();
    await expectLater(
      state.commitDataImport(replacePreview, confirmed: true),
      throwsStateError,
    );
    expect(state.exportJson(), beforeJson);
  });

  test('restoreBackup aceita snapshot legado preservando preferências, layouts e histórico', () async {
    final h = await _makeHistory();
    await h.history.capture(
      _portfolio(ticker: 'ALFA', balance: 100),
      DateTime(2026, 6, 3, 9),
    );
    final state = AppState.preview(
      _portfolio(ticker: 'ALFA', balance: 100),
      localHistory: h.history,
    );
    await state.updatePreferences(
      (p) => p.copyWith(theme: ThemeMode.light, window: AnalysisWindow.year),
    );
    await state.setLayouts(
      const Layouts().save('Salvo', {Tile.allocation: true}),
    );

    final legacyRaw = jsonEncode({
      'positions': [
        {
          'ticker': 'OLD3',
          'assetClass': 'acoes_br',
          'quantity': 5,
          'currentPrice': 20,
        },
      ],
    });
    final preview = state.previewDataImport(
      legacyRaw,
      DataImportMode.restoreBackup,
    );
    expect(preview.valid, isTrue);
    expect(preview.isLegacy, isTrue);
    expect(
      preview.policies[DataCollection.portfolio],
      CollectionAction.replace,
    );
    expect(
      preview.policies[DataCollection.preferences],
      CollectionAction.preserve,
    );
    expect(preview.policies[DataCollection.layouts], CollectionAction.preserve);
    expect(preview.policies[DataCollection.history], CollectionAction.preserve);
    expect(preview.policies[DataCollection.privacy], CollectionAction.preserve);

    await state.commitDataImport(preview, confirmed: true);
    expect(state.s.positions.single.ticker, 'OLD3');
    expect(state.preferences.local.theme, ThemeMode.light);
    expect(state.preferences.local.window, AnalysisWindow.year);
    expect(state.preferences.layouts.active, 'Salvo');
    expect(h.history.records, hasLength(1));
  });
}
