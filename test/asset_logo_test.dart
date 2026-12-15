import 'dart:io';

import 'package:comprei_no_topo/design_system/cnt_asset_logo.dart';
import 'package:comprei_no_topo/logo_manifest.dart';
import 'package:comprei_no_topo/logos.dart';
import 'package:comprei_no_topo/main_gallery.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _BrokenBundle extends CachingAssetBundle {
  _BrokenBundle(this.missing);
  final bool missing;
  final requested = <String>{};

  @override
  Future<ByteData> load(String key) async {
    if (!key.startsWith('assets/logos/')) return rootBundle.load(key);
    requested.add(key);
    if (missing) throw FlutterError('Missing asset');
    return ByteData.sublistView(Uint8List.fromList([255, 0, 255]));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('L01–03, L14 market and legacy class restrict the same lookup', () {
    expect(resolveLogo(' petr4 ', market: ' b3 ')?.file, 'PETR4.svg');
    expect(resolveLogo('PETR4', market: 'US'), isNull);
    expect(hasLogo('PETR4', 'stocks_eua'), isFalse);
    expect(logoKeyFor('Petr4', ' ACOES_BR '), 'PETR4');
    expect(logoKeyFor('brk.b'), 'BRK-B');
    expect(logoKeyFor('GOOG', 'acoes_br'), isNull);
  });

  test('L04–08, L10 no brand from class, prefix or manager', () {
    for (final (ticker, category) in const [
      ('', 'renda_fixa'),
      ('RDB-NUNCA', 'renda_fixa'),
      ('CDB', 'renda_fixa'),
      ('TESOURO', 'tesouro'),
      ('PREV', 'previdencia'),
      ('ETH', 'cripto'),
      ('BTC', 'fiis'),
      ('BTLG11', 'fiis'),
      ('BBSE3', 'acoes_br'),
    ]) {
      expect(hasLogo(ticker, category), isFalse, reason: ticker);
    }
    expect(logoKeyFor(' rdb-nu-2027 ', 'renda_fixa'), 'NUBANK');
    expect(resolveLogo('RDB-NU-2029', market: 'BR')?.issuer, 'NUBANK');
    expect(logoKeyFor(' bitcoin ', 'cripto'), 'BTC');
    expect(hasLogo('BTC'), isTrue);
  });

  test('L13 one inventory record per local file and identity', () {
    final files = Directory('assets/logos')
        .listSync()
        .map((f) => f.path.split(Platform.pathSeparator).last);
    expect(logoManifest.map((e) => e.file), unorderedEquals(files));
    expect(
      logoManifest.map((e) => (e.market, e.instrument)).toSet(),
      hasLength(logoManifest.length),
    );
    for (final e in logoManifest) {
      expect(e.origin, isNotEmpty);
      expect(e.condition, isNotEmpty);
      expect(DateTime.tryParse(e.checked), isNotNull);
      expect(e.file, matches(r'^[A-Z0-9-]+\.(svg|png)$'));
      expect(
        resolveLogo(e.instrument, market: e.market),
        e.status == LogoStatus.legacy ? e : null,
      );
      if (e.file.endsWith('.svg')) {
        final svg = File('assets/logos/${e.file}').readAsStringSync();
        expect(
          svg,
          isNot(
            contains(
              RegExp(r'<image|href\s*=|url\(https?:', caseSensitive: false),
            ),
          ),
        );
      }
    }
  });

  for (final missing in [false, true]) {
    testWidgets('L09 local SVG and PNG fallback, missing=$missing', (
      tester,
    ) async {
      final bundle = _BrokenBundle(missing);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(CntTheme.light),
          home: DefaultAssetBundle(
            bundle: bundle,
            child: const Row(
              children: [AssetLogo('PETR4'), CntAssetLogo('GOOG')],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        bundle.requested,
        containsAll(['assets/logos/PETR4.svg', 'assets/logos/GOOG.png']),
      );
      expect(find.byType(Monogram), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('L09–12 offline, 200%, both themes, decorative logos', (
    tester,
  ) async {
    final fonts = FontLoader(CntTheme.fontFamily);
    for (final weight in ['Regular', 'Bold']) {
      fonts.addFont(
        rootBundle.load('assets/fonts/plex/IBMPlexSans-$weight.ttf'),
      );
    }
    await fonts.load();
    const sample = Key('identity');
    await tester.pumpWidget(const MaterialApp(home: SizedBox(key: sample)));
    final context = tester.element(find.byKey(sample));
    await tester.runAsync(
      () => precacheImage(const AssetImage('assets/logos/GOOG.png'), context),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: sample,
            child: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final theme in [CntTheme.light, CntTheme.dark])
                    Theme(
                      data: buildTheme(theme),
                      child: Material(
                        color: theme.surfaceCanvas,
                        child: Column(
                          children: [
                            for (final ticker in [
                              'PETR4',
                              'GOOG',
                              'BTC',
                              'DEMO',
                              '',
                            ])
                              SizedBox(
                                height: 56,
                                width: 320,
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    for (final size in [24.0, 32.0, 40.0])
                                      CntAssetLogo(ticker, size: size),
                                    SizedBox(
                                      width: 128,
                                      child: Text(
                                        ticker.isEmpty ? '—' : ticker,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Monogram), findsNWidgets(12));
    expect(
      find.byWidgetPredicate(
        (widget) => widget is RawImage && widget.image != null,
      ),
      findsNWidgets(6),
    );
    expect(find.bySemanticsLabel('DEMO'), findsNWidgets(2));
    for (final element in find.byType(CntAssetLogo).evaluate()) {
      expect(element.size, Size.square((element.widget as CntAssetLogo).size));
    }
    await expectLater(
      find.byKey(sample),
      matchesGoldenFile('goldens/asset_logo.png'),
    );
  });

  testWidgets('L15 standalone DEV gallery', (tester) async {
    await tester.pumpWidget(const GalleryApp());
    await tester.pumpAndSettle();
    expect(find.byType(CntAssetLogo), findsNothing);
    final add = find.text('Adicionar exemplo');
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.byType(CntAssetLogo), findsNWidgets(3));
    expect(
      File('lib/main.dart').readAsStringSync(),
      isNot(contains('main_gallery')),
    );
  });
}
