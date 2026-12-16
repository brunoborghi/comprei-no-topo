import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:comprei_no_topo/design_system/cnt_app_shell.dart';
import 'package:comprei_no_topo/format.dart';
import 'package:comprei_no_topo/main.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/privacy.dart';
import 'package:comprei_no_topo/privacy_export.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemoryPicker extends FilePickerPlatform {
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
    if (reject) throw StateError('SENTINELA');
    files[fileName] = bytes;
    return Uri.file(fileName);
  }
}

class MemoryPreferences extends Fake implements SharedPreferencesAsync {
  final values = <String, Object>{};
  @override
  Future<bool?> getBool(String key) async => values[key] as bool?;
  @override
  Future<void> setBool(String key, bool value) async {
    values[key] = value;
  }
}

AppState fixture() => AppState.preview(
  Snapshot.fromJson({
    'positions': [
      {'assetClass': 'renda_fixa', 'ticker': 'SENTINELA', 'balance': 924681},
    ],
  }),
);

void main() {
  testWidgets('backup cancellation, round trip and separate fallback consent', (
    tester,
  ) async {
    final st = fixture();
    final old = FilePickerPlatform.instance;
    final picker = MemoryPicker();
    FilePickerPlatform.instance = picker;
    addTearDown(() => FilePickerPlatform.instance = old);
    await tester.pumpWidget(
      AppScope(
        state: st,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => disclose(context, Disclosure.snapshot),
                child: const Text('Salvar'),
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

    await tap('Salvar');
    await tap('Cancelar');
    expect(picker.files, isEmpty);
    await tap('Salvar');
    await tap('Confirmar dados reais');
    expect(picker.files.keys.single, isNot(contains('SENTINELA')));
    final data = utf8.decode(picker.files.values.single);
    expect(data, st.exportJson());
    final restored = AppState.preview(Snapshot.fromJson(jsonDecode(data)));
    expect(restored.total, st.total);
    picker.reject = true;
    await tap('Salvar');
    await tap('Confirmar dados reais');
    expect(find.text(Disclosure.copy.label), findsOneWidget);
    expect(find.textContaining('SENTINELA'), findsNothing);
    await tap('Cancelar');
    expect(st.privacy.masked, isTrue);
  });

  test(
    'legacy settings, restart, invalid preference and fail closed states',
    () async {
      final store = MemoryPreferences();
      expect((await PrivacyGuard.read(store)).masked, isTrue);
      for (final masked in [false, true]) {
        await PrivacyGuard(masked: masked).persist(store);
        expect((await PrivacyGuard.read(store)).masked, masked);
      }
      store.values[PrivacyGuard.key] = 'false';
      await expectLater(PrivacyGuard.read(store), throwsA(isA<TypeError>()));
      final st = fixture();
      await st.setMasked(false);
      st.loading = true;
      expect(st.privacy.masked, isTrue);
      st.loading = false;
      st.error = 'Falha';
      expect(st.privacy.masked, isTrue);
    },
  );

  test('protected adapter is lazy and preserves financial inputs', () async {
    final st = fixture();
    final original = st.exportJson();
    expect(
      st.privacy.present(neutral: 0, financial: () => fail('adapter called')),
      0,
    );
    await st.setMasked(false);
    expect(st.privacy.present(neutral: 0.0, financial: () => st.total), 924681);
    await st.setMasked(true);
    expect(st.total, 924681);
    expect(st.exportJson(), original);
    expect(st.privacy.masked, isTrue);
    expect(const PrivacyGuard().masked, isTrue);
  });

  test('inspect protected document and archive contents', () async {
    final pdf = latin1.decode(await protectedReport(ProtectedReport.pdf));
    expect(pdf, startsWith('%PDF'));
    expect(pdf, contains('Oculto'));
    final zip = ZipDecoder().decodeBytes(
      await protectedReport(ProtectedReport.csv),
      verify: true,
    );
    expect(zip.files.single.name, 'mascarado.csv');
    final csv = utf8.decode(zip.files.single.content as List<int>);
    expect(
      csv.split('\r\n').where((line) => line.endsWith(';Oculto')),
      hasLength(4),
    );
    for (final data in [pdf, csv]) {
      expect(data, isNot(contains('SENTINELA')));
      expect(data, isNot(contains('924681')));
    }
  });

  testWidgets('mask removes modal, messages and offstage financial pages', (
    tester,
  ) async {
    final st = fixture();
    await st.setMasked(false);
    await tester.pumpWidget(AppScope(state: st, child: const CompreiApp()));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(CntAppShell));
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('SENTINELA mensagem')));
    showDialog<void>(
      context: context,
      builder: (_) => const AlertDialog(title: Text('SENTINELA modal')),
    );
    await tester.pump();
    expect(find.byType(AlertDialog), findsOneWidget);
    await st.setMasked(true);
    await tester.pump();
    expect(find.textContaining('SENTINELA', skipOffstage: false), findsNothing);
    expect(find.byType(IndexedStack, skipOffstage: false), findsNothing);
    expect(find.byType(ProtectedHome), findsOneWidget);
  });

  testWidgets(
    'load failure keeps private messages and content outside the tree',
    (tester) async {
      final st = fixture()
        ..error = 'SENTINELA 924681'
        ..quoteMsg = 'SENTINELA';
      await tester.pumpWidget(AppScope(state: st, child: const CompreiApp()));
      await tester.pumpAndSettle();
      expect(find.byType(ProtectedHome), findsOneWidget);
      expect(
        find.textContaining('SENTINELA', skipOffstage: false),
        findsNothing,
      );
      expect(
        tester.widget<IconButton>(find.byKey(const Key('cnt-mask'))).onPressed,
        isNull,
      );
      expect(find.byType(IndexedStack, skipOffstage: false), findsNothing);
    },
  );

  testWidgets('P17 protected geometry across navigation breakpoints', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final width in [599.0, 600.0, 1023.0, 1024.0]) {
      tester.view.physicalSize = Size(width, 900);
      List<Rect>? reference;
      for (final balance in [924681.0, 17.0]) {
        final st = fixture();
        st.s.positions.single.balance = balance;
        st.s.portfolio.targetPatrimony = balance * 2;
        await tester.pumpWidget(AppScope(state: st, child: const CompreiApp()));
        await tester.pumpAndSettle();
        final geometry = find.byType(Text).evaluate().map((e) {
          final box = e.renderObject! as RenderBox;
          return box.localToGlobal(Offset.zero) & box.size;
        }).toList();
        expect(geometry, isNotEmpty);
        reference ??= geometry;
        expect(geometry, reference);
        expect(find.byType(IndexedStack, skipOffstage: false), findsNothing);
        expect(find.bySemanticsLabel(RegExp(r'SENTINELA|R\$')), findsNothing);
        await st.setMasked(false);
        await tester.pumpAndSettle();
        expect(find.byType(CntAppShell), findsOneWidget);
        expect(find.textContaining(brl(balance)), findsWidgets);
        final panel = find.byKey(const Key('cnt-portfolio-financial-panel'));
        if (width >= 1024) {
          expect(panel, findsOneWidget);
          expect(
            find.descendant(
              of: panel,
              matching: find.byType(LinearProgressIndicator),
            ),
            findsOneWidget,
          );
        } else {
          expect(panel, findsNothing);
        }
        await st.setMasked(true);
        await tester.pumpAndSettle();
        expect(panel, findsNothing);
        expect(
          find.textContaining(brl(balance), skipOffstage: false),
          findsNothing,
        );
      }
    }
  });

  testWidgets(
    'masked tree omits financial stack, chart geometry, text and semantics',
    (tester) async {
      final st = fixture();
      await tester.pumpWidget(AppScope(state: st, child: const CompreiApp()));
      expect(find.byType(IndexedStack, skipOffstage: false), findsNothing);
      expect(find.byType(ProtectedHome), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byTooltip('Mostrar carteira'), findsOneWidget);
      final secret = RegExp('SENTINELA|924[.]?681');
      for (final tooltip in tester.widgetList<Tooltip>(
        find.byType(Tooltip, skipOffstage: false),
      )) {
        expect(
          tooltip.message ?? tooltip.richMessage?.toPlainText() ?? '',
          isNot(matches(secret)),
        );
      }
      expect(find.textContaining(secret, skipOffstage: false), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Máscara ativa')), findsOneWidget);
      expect(find.bySemanticsLabel(secret), findsNothing);
      await tester.tap(find.byTooltip('Mostrar carteira'));
      await tester.pumpAndSettle();
      expect(find.byType(CntAppShell), findsOneWidget);
      await st.setMasked(true);
      await tester.pumpAndSettle();
      expect(find.byType(IndexedStack, skipOffstage: false), findsNothing);
    },
  );

  testWidgets(
    'clipboard consent is single use and does not reveal the screen',
    (tester) async {
      final st = fixture();
      final writes = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            writes.add(call.arguments['text'] as String);
          }
          return null;
        },
      );
      await tester.pumpWidget(
        AppScope(
          state: st,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => disclose(context, Disclosure.copy),
                  child: const Text('Copiar'),
                ),
              ),
            ),
          ),
        ),
      );
      for (final consent in [false, true, false]) {
        await tester.tap(find.text('Copiar'));
        await tester.pumpAndSettle();
        final before = writes.length;
        await tester.tap(
          find.text(consent ? 'Confirmar dados reais' : 'Cancelar'),
        );
        await tester.pumpAndSettle();
        expect(writes.length, before + (consent ? 1 : 0));
        expect(st.privacy.masked, isTrue);
      }
      expect(writes.single, st.exportJson());
    },
  );
}
