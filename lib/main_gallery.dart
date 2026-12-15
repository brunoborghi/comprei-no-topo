import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import 'design_system/design_system.dart';
import 'theme.dart';

// Ponto de entrada separado, sem AppState, armazenamento ou serviços de dados.
void main() {
  if (!kDebugMode) throw UnsupportedError('Use lib/main.dart');
  runApp(const GalleryApp());
}

class GalleryApp extends StatefulWidget {
  const GalleryApp({super.key});

  @override
  State<GalleryApp> createState() => _GalleryAppState();
}

class _GalleryAppState extends State<GalleryApp> {
  ThemeMode mode = ThemeMode.system;
  bool saved = false;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'cnt-gallery-dev-only',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(CntTheme.light),
    darkTheme: buildTheme(CntTheme.dark),
    themeMode: mode,
    themeAnimationDuration: CntTheme.transition(context),
    home: Builder(
      builder: (context) {
        final t = context.cnt;
        final type = Theme.of(context).textTheme;
        const gap = SizedBox(height: CntTheme.gridGap);
        return Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(CntTheme.pagePadding),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        runSpacing: CntTheme.sectionGap,
                        children: [
                          BrandMark(
                            height: 48,
                            variant: t.isDark
                                ? BrandMarkVariant.canonical
                                : BrandMarkVariant.onLight,
                          ),
                          CntThemeSelector(
                            mode: mode,
                            onChanged: (m) => setState(() => mode = m),
                          ),
                        ],
                      ),
                      gap,
                      Text('Galeria de componentes', style: type.headlineSmall),
                      Text(
                        'DEV  ·  Dados fictícios',
                        style: type.bodyMedium!.copyWith(color: t.accent),
                      ),
                      gap,
                      const FoundationSample(),
                      gap,
                      CntSectionCard(
                        title: 'Controles',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const TextField(
                              decoration: InputDecoration(
                                labelText: 'Nome do exemplo',
                                prefixIcon: Center(
                                  widthFactor: 1,
                                  heightFactor: 1,
                                  child: CntGlyph(CntIcon.search),
                                ),
                              ),
                            ),
                            gap,
                            Wrap(
                              spacing: CntTheme.iconGap,
                              runSpacing: CntTheme.iconGap,
                              children: [
                                FilledButton.icon(
                                  onPressed: () =>
                                      setState(() => saved = !saved),
                                  icon: CntGlyph(
                                    saved ? CntIcon.check : CntIcon.plus,
                                    color: t.onPrimary,
                                  ),
                                  label: Text(
                                    saved
                                        ? 'Remover exemplo'
                                        : 'Adicionar exemplo',
                                  ),
                                ),
                                const OutlinedButton(
                                  onPressed: null,
                                  child: Text('Indisponível'),
                                ),
                              ],
                            ),
                            Semantics(
                              liveRegion: true,
                              child: saved
                                  ? Padding(
                                      padding: const EdgeInsets.only(
                                        top: CntTheme.sectionGap,
                                      ),
                                      child: Text(
                                        'Exemplo adicionado.',
                                        style: TextStyle(color: t.positive),
                                      ),
                                    )
                                  : const CntEmptyState(
                                      title: 'Nenhum exemplo adicionado.',
                                      subtitle: 'A lista está vazia.',
                                    ),
                            ),
                          ],
                        ),
                      ),
                      if (saved) ...[
                        gap,
                        Wrap(
                          spacing: CntTheme.gridGap,
                          runSpacing: CntTheme.iconGap,
                          children: [
                            for (final (symbol, market, size) in const [
                              ('PETR4', 'B3', 24.0),
                              ('GOOG', 'US', 32.0),
                              ('DEMO', 'B3', 40.0),
                            ])
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CntAssetLogo(
                                    symbol,
                                    market: market,
                                    size: size,
                                  ),
                                  const SizedBox(width: CntTheme.iconGap),
                                  Text(symbol),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class FoundationSample extends StatelessWidget {
  const FoundationSample({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.cnt;
    final type = Theme.of(context).textTheme;
    return CntSectionCard(
      title: 'Saldo de demonstração',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(r'R$ 1.250,00', style: type.displaySmall),
          const SizedBox(height: CntTheme.sectionGap),
          const Wrap(
            spacing: CntTheme.iconGap,
            runSpacing: CntTheme.iconGap,
            children: [
              CntMetricPill.variation(-1.5),
              CntMetricPill.rentability(3.4),
            ],
          ),
          const SizedBox(height: CntTheme.gridGap),
          Wrap(
            spacing: CntTheme.gridGap,
            runSpacing: CntTheme.iconGap,
            children: [
              for (final (name, color) in [
                ('Marca', t.primary),
                ('Informação', t.info),
                ('Ganho', t.positive),
                ('Perda', t.negative),
                ('Alerta', t.warning),
              ])
                Text(
                  name,
                  style: type.bodySmall!.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
