import 'package:comprei_no_topo/history/history.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/pages/intelligence.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'local overview, filtering, capture, confirm deletion and import isolation',
    (tester) async {
      tester.view.physicalSize = const Size(400, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final s = Snapshot.fromJson({
        'positions': [
          {'ticker': 'TEST', 'assetClass': 'renda_fixa', 'balance': 100},
        ],
      });
      final h = History(
        read: () async => null,
        write: (_, _) async {},
        capacity: (_) async => false,
      );
      await h.load();
      final st = AppState.preview(s, localHistory: h);
      await st.setMasked(false);
      await tester.pumpWidget(
        AppScope(
          state: st,
          child: MaterialApp(
            theme: buildTheme(CntTheme.light),
            home: const Scaffold(body: IntelligenceCard()),
          ),
        ),
      );
      expect(find.textContaining('duas capturas'), findsOneWidget);
      await tester.tap(find.text('Analisar histórico'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Histórico indisponível'), findsOneWidget);
      await h.capture(s, DateTime(2020));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1M'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Histórico indisponível'), findsOneWidget);
      await tester.tap(find.text('Tudo'));
      await tester.tap(find.text('Atualizar e capturar'));
      await tester.pumpAndSettle();
      expect(h.records, hasLength(2));
      expect(find.textContaining('Variação calculada'), findsOneWidget);
      final old = h.backup();
      st.importJson('{"positions":[]}');
      await tester.pumpAndSettle();
      expect(h.backup(), old);
      await tester.tap(find.byType(ExpansionTile).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir captura'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(h.records, hasLength(2));
      await tester.tap(find.text('Excluir captura'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      expect(h.records, hasLength(1));
    },
  );
}
