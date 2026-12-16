import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import 'design_system/design_system.dart';
import 'pages/dashboard/editor.dart';
import 'pages/dashboard/layout.dart';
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
  bool financial = false;
  bool interactions = false;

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
                      if (interactions) ...[
                        TextButton(
                          onPressed: () => setState(() => interactions = false),
                          child: const Text('Voltar à base'),
                        ),
                        const InteractionSample(),
                      ] else if (financial) ...[
                        TextButton(
                          onPressed: () => setState(() => financial = false),
                          child: const Text('Voltar à base'),
                        ),
                        const FinancialSample(),
                      ] else ...[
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
                          gap,
                          OutlinedButton(
                            onPressed: () => setState(() => financial = true),
                            child: const Text('Componentes financeiros'),
                          ),
                          TextButton(
                            onPressed: () =>
                                setState(() => interactions = true),
                            child: const Text('Interações'),
                          ),
                        ],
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

class FinancialSample extends StatefulWidget {
  const FinancialSample({super.key});
  @override
  State<FinancialSample> createState() => _FinancialSampleState();
}

class _FinancialSampleState extends State<FinancialSample> {
  bool masked = true;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.square(CntTheme.touchTarget),
        ),
        onPressed: () => setState(() => masked = !masked),
        child: Text(masked ? 'Mostrar dados' : 'Ocultar dados'),
      ),
      const SizedBox(height: CntTheme.gridGap),
      CntFinancialScope(masked: masked, builder: _sample),
    ],
  );

  Widget _sample(BuildContext context) {
    final t = context.cnt;
    const gap = SizedBox(height: CntTheme.gridGap);
    const series = [120.0, 180.0, 150.0, 220.0];
    const bandsDark = [
      0xff30263f,
      0xff413063,
      0xff6243a0,
      0xff8155d0,
      0xffb294ff,
    ];
    const bandsLight = [
      0xffeee7fc,
      0xffded0ff,
      0xffbca3f6,
      0xff9166df,
      0xff6335c9,
    ];
    final bands = t.isDark ? bandsDark : bandsLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CntKpiCard(
          featured: true,
          title: 'Patrimônio',
          value: r'R$ 123.456.789.012,34',
          sub: 'BRL · Dez 2026 · Demo · 100%',
          icon: Icons.wallet,
          color: t.primary,
          details: const Wrap(
            spacing: CntTheme.iconGap,
            children: [
              CntMetricPill.variation(-1.5),
              CntMetricPill.rentability(3.4),
            ],
          ),
        ),
        gap,
        CntChartContainer(
          title: 'Recebimentos',
          subtitle: 'BRL · Set–Dez 2026 · Demo · 100%',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Sparkline(
                series,
                color: t.primary,
                height: 96,
                label: (i, v) => 'Mês ${i + 9} · R\$ $v',
              ),
              const Text(r'Set R$ 120 · Out R$ 180 · Nov R$ 150 · Dez R$ 220'),
              gap,
              const Text('Meta recebida · 60%'),
              ProgressBar(value: .6, color: t.primary, marker: .8),
              gap,
              const Text('Intensidade mensal · menor a maior'),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final (i, b) in bands.indexed)
                    Container(
                      color: Color(b),
                      padding: const EdgeInsets.all(CntTheme.iconGap),
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          color: Color(b).computeLuminance() > .179
                              ? Colors.black
                              : Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        gap,
        const CntAssetRow(
          ticker: 'PETR4',
          market: 'B3',
          name: 'Petróleo · exemplo local',
          balance: r'R$ 123.456.789.012,34',
          performance: '+12,30%',
        ),
        gap,
        const CntAssetRow(
          ticker: 'DEMO',
          name: 'Empresa sintética sem logo',
          balance: 'USD 100.00',
          performance: 'N/D',
        ),
        gap,
        CntSectionCard(
          title: 'Proventos',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (status, amount, method) in const [
                (
                  CntFinancialStatus.confirmed,
                  '120,00',
                  'Total conciliado com o extrato.',
                ),
                (
                  CntFinancialStatus.zero,
                  '0,00',
                  'Extrato completo sem pagamentos.',
                ),
                (
                  CntFinancialStatus.partial,
                  '45,00',
                  'Falta o extrato de uma conta.',
                ),
                (
                  CntFinancialStatus.received,
                  '85,00',
                  'Créditos liquidados no período.',
                ),
                (
                  CntFinancialStatus.announced,
                  '30,00',
                  'Comunicado com pagamento futuro.',
                ),
                (
                  CntFinancialStatus.estimated,
                  '15,00',
                  'Cenário ilustrativo sem confirmação.',
                ),
              ]) ...[
                CntFinancialValue(
                  status: status,
                  value: 'R\$ $amount',
                  currency: 'BRL',
                  period: 'Dez 2026',
                  source: 'Demo',
                  coverage: status == CntFinancialStatus.partial
                      ? '1 de 2 contas'
                      : '2 de 2 contas',
                  method: method,
                ),
                gap,
              ],
              const CntFinancialValue.unavailable(
                reason: 'Extrato ausente',
                currency: 'BRL',
                period: 'Nov 2026',
                source: 'Demo',
                coverage: 'Sem dados',
                method: 'É preciso um extrato para confirmar pagamentos.',
              ),
            ],
          ),
        ),
        const CntEmptyState(
          title: 'Sem eventos',
          subtitle: 'Não há eventos no período selecionado.',
        ),
      ],
    );
  }
}

class InteractionSample extends StatefulWidget {
  const InteractionSample({super.key});
  @override
  State<InteractionSample> createState() => _InteractionSampleState();
}

class _InteractionSampleState extends State<InteractionSample> {
  final search = TextEditingController();
  Layouts layouts = const Layouts();
  int tab = 0, period = 1;
  Set<String> filters = {};
  bool masked = true;
  static const tabs = {0: 'Agenda', 1: 'Documentos', 2: 'Notícias'};
  static const options = {
    'A': 'Ações',
    'F': 'Fundos imobiliários',
    'R': 'Renda fixa',
  };
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CntSectionCard(
    title: 'Interações',
    trailing: TextButton(
      onPressed: () => setState(() {
        masked = !masked;
        search.clear();
        filters = {};
      }),
      child: Text(masked ? 'Mostrar dados' : 'Ocultar dados'),
    ),
    child: CntFinancialScope(
      masked: masked,
      builder: (_) {
        const gap = SizedBox(height: CntTheme.sectionGap);
        final rows = options.entries.where(
          (e) =>
              (filters.isEmpty || filters.contains(e.key)) &&
              e.value.toLowerCase().contains(search.text.trim().toLowerCase()),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CntSearch(controller: search, onChanged: (_) => setState(() {})),
            gap,
            CntFilters(
              options: options,
              value: filters,
              onChanged: (v) => setState(() => filters = v),
            ),
            gap,
            CntTabs(
              options: tabs,
              value: tab,
              onChanged: (v) => setState(() => tab = v),
            ),
            gap,
            CntTabs.periods(
              options: const {1: '1M', 3: '3M', 6: '6M', 12: '1A'},
              value: period,
              onChanged: (v) => setState(() => period = v),
            ),
            gap,
            Semantics(
              liveRegion: true,
              child: Text(
                '${tabs[tab]} · ${period == 1 ? "1 mês" : "$period meses"} · ${rows.length} resultados',
              ),
            ),
            for (final row in rows) Text('DEMO-${row.key} · ${row.value}'),
            gap,
            Text('Layout · ${layouts.active}'),
            TextButton(
              onPressed: () async {
                final next = await Navigator.of(context).push<Layouts>(
                  MaterialPageRoute(
                    builder: (_) => LayoutEditorForm(
                      layouts,
                      header: AppBar(title: const Text('DEV')),
                    ),
                  ),
                );
                if (mounted && next != null) setState(() => layouts = next);
              },
              child: const Text('Personalizar'),
            ),
          ],
        );
      },
    ),
  );
}
