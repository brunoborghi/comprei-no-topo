import 'dart:async';
import 'dart:convert';

import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/pages/dashboard/layout.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  AppState preview([Future<void> Function(String)? writer]) => AppState.preview(
    Snapshot.fromJson({'positions': []}),
    transactionWriter: writer,
  );

  test(
    'versão futura mantém a carteira disponível sem sobrescrever preferências',
    () async {
      final state = AppState.preview(
        Snapshot.fromJson({'positions': []}),
        settings: {
          'theme': 'dark',
          'preferences': {'version': 99},
        },
      );
      expect(state.canEditPreferences, isFalse);
      expect(state.themeMode, ThemeMode.dark);
      await expectLater(state.updatePreferences((p) => p), throwsStateError);
      expect(state.error, isNull);
    },
  );

  test('migração idempotente e defaults legados', () {
    final p = LocalPreferences.fromSettings({'theme': 'light'});
    expect(p.theme, ThemeMode.light);
    expect(p.income, IncomeBasis.net);
    expect(p.matrix, MatrixScale.global);
    expect(p.window.months, isNull);
    expect(
      LocalPreferences.fromSettings({'preferences': p.toJson()}).toJson(),
      p.toJson(),
    );
    expect(
      () => LocalPreferences.fromSettings({
        'preferences': {'version': 2},
      }),
      throwsFormatException,
    );
  });
  test('publica após gravar, reinicia e preserva escopos', () async {
    final gate = Completer<void>();
    late String saved;
    final state = preview((data) async {
      saved = data;
      await gate.future;
    });
    var notifications = 0;
    state.addListener(() => notifications++);
    final write = state.updatePreferences(
      (p) => p.copyWith(
        theme: ThemeMode.light,
        density: Density.compact,
        benchmark: ReferenceIndex.ipca,
        window: AnalysisWindow.year,
        income: IncomeBasis.gross,
        matrix: MatrixScale.row,
        reduceMotion: true,
        textScale: 1.3,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(state.themeMode, ThemeMode.dark);
    expect(notifications, 0);
    gate.complete();
    await write;
    expect(notifications, 1);
    final restored = AppState.preview(
      Snapshot.fromJson({'positions': []}),
      settings: jsonDecode(saved)['settings'],
    ).preferences.local;
    expect(restored.toJson(), state.preferences.local.toJson());
    await state.resetPreferences(PreferenceScope.analysis);
    expect(state.preferences.local.benchmark, isNull);
    expect(state.preferences.local.textScale, 1.3);
    expect(state.themeMode, ThemeMode.light);
    await state.resetPreferences(PreferenceScope.accessibility);
    expect(state.preferences.local.textScale, 1);
    await state.resetPreferences(PreferenceScope.appearance);
    expect(state.themeMode, ThemeMode.system);
  });
  test('erro, rollback e próxima gravação na fila', () async {
    var writes = 0;
    final state = preview((_) async {
      if (++writes == 1) throw StateError('disk');
    });
    final first = state.updatePreferences(
      (p) => p.copyWith(theme: ThemeMode.light),
    );
    final second = state.updatePreferences(
      (p) => p.copyWith(reduceMotion: true),
    );
    await expectLater(first, throwsStateError);
    await second;
    expect(state.themeMode, ThemeMode.dark);
    expect(state.preferences.local.reduceMotion, isTrue);
    await expectLater(
      state.updatePreferences((p) => p.copyWith(textScale: double.nan)),
      throwsArgumentError,
    );
    expect(writes, 2);
  });
  test(
    'layout válido sobrevive ao reinício e à rejeição de layout inválido',
    () async {
      final state = preview();
      await state.setLayouts(const Layouts().save('Teste', {Tile.news: true}));
      await expectLater(
        state.setLayouts(const Layouts('ausente')),
        throwsArgumentError,
      );
      expect(state.preferences.layouts.active, 'Teste');
      final restarted = preview();
      await restarted.ensureLayouts();
      expect(restarted.preferences.layouts.current, {Tile.news: true});
      expect(
        () => Layouts.decode(
          '{"version":1,"custom":{"A":["nav","nav"]},"active":"A"}',
        ),
        throwsFormatException,
      );
      await restarted.resetPreferences(PreferenceScope.dashboard);
      final reset = await Layouts.read();
      expect(reset.active, 'Executivo');
      expect(reset.custom['Teste'], {Tile.news: true});
      expect(presets['Analítico'], hasLength(11));
    },
  );
  test('guarda única, reset protegido e exportação sem segredo', () async {
    final state = preview()..workerToken = 'sentinela';
    expect(state.preferences.privacy.masked, isTrue);
    await state.setMasked(false);
    expect(state.preferences.privacy, same(state.privacy));
    await state.resetPreferences(PreferenceScope.privacy);
    expect(state.privacy.masked, isTrue);
    expect(state.exportJson(), isNot(contains('sentinela')));
    expect(state.preferences.local.toJson(), isNot(contains('workerToken')));
  });
}
