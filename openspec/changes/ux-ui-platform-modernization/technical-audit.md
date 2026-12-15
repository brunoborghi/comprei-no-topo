# Auditoria técnica estática — 2026-12-14
Baseline main d728b2a3895457a41ec3aa644ab3ca8c26faa20a0f0f47bdd95e21e2f9577e85. Árvore recursiva não truncada. Inventário completo de caminhos, revisão dirigida de fontes; não auditoria dinâmica nem revisão linha a linha de todos arquivos.
## Inventário e riscos
- lib/state.dart (681 linhas), models.dart (791): AppState ChangeNotifier, cálculos classTotal/classReturn/weightedReturn, transações, import/export, captura. Extrair cálculos puros incrementalmente com testes de paridade; não alterar schema sem delta.
- lib/history/{analysis,record,storage,export,storage_io,storage_web}.dart e IntelligencePage (411 linhas): histórico já existe; reconciliar change portfolio-intelligence-history em main, preservar snapshots e testes history_analysis/io/privacy/web/widget/test. Não reimplementar do zero.
- Dashboard resumo.dart (1406 linhas): Top5, Hero, KPI, metas, evolução, alocação, aporte, próximos eventos. rentab.dart (463) carteiraCurve: auditar proveniência antes reutilizar como retorno real.
- carteira.dart (519): AssetRow e wideRow; preservar funcionalidades, migrar tabela/cards e detalhes. proventos.dart (547): _matrix, _bar, DivTile existentes; evoluir heatmap, não duplicar. lancamentos.dart (476): NovoForm e filtros; preservar validação e CRUD. eventos.dart (778): agenda/documentos/notícias, notice routing e informes; preservar notificações Android, links e CVM. config.dart (446): importação arquivo/paste, export, restore, metas; preservar operações.
- Design system existente: brand_mark, cnt_app_shell, cnt_navigation, cnt_theme, cnt_asset_logo, cnt_chart_container, cnt_micro_charts, cnt_kpi_card, cnt_metric_pill, cnt_section_card, cnt_empty_state, layout. Evoluir, evitar componentes paralelos.
- Logos: 37 arquivos em assets/logos; lib/logos.dart mapa estático e AssetLogo, CntAssetLogo wrapper. Risco confirmado: logoKeyFor retorna NUBANK para qualquer renda_fixa e BTC para qualquer cripto sem correspondência direta. Corrigir para identidade comprovada ou fallback neutro; normalizar mercado/ticker, não confundir emissor com gestor. tool/fetch_logos.py usa Brapi/FMP/Parqet e grava proveniência em /tmp, não manifesto durável; licença e cobertura não comprovadas. Não executar script sobre carteira real. Validar SVG/PNG e fallback.
- issuer_map.dart catálogo local ticker/root/CNPJ/CVM; não presumir que cobre estrangeiros. 
- Fontes: quotes.dart Worker Web/Yahoo Android, FX, freshness, lote seis; feed.dart/cvm_ipe.dart/fii_cvm.dart/news_rss.dart/events_projection.dart/bench.dart inventariados, revisão detalhada pendente. Focus novo adaptador público com cache local; sem enviar carteira.
- CI build.yml já executa Worker npm test, self-test CVM, flutter pub get/analyze/test, Web release, Android debug/release/AAB validação. Não disparar deploy. worker.yml separado. 12 arquivos test/ na árvore; cobertura efetiva não medida.
- OpenSpec baseline: design-system-and-branding, holdings-and-rebalancing, dividends-and-income, transactions-and-import, portfolio-overview, benchmarks-and-charts, events-calendar-and-news. Há change add-brand-identity-and-design-system ativo e arquivado; histórico e pipeline ativos. Reconciliar nomes e deltas sem arquivar/reorganizar sem autorização. 
## Gates pendentes
P0 bloqueadores: checkout SHA, baseline executável, diff branch/main, leitura integral specs e fórmulas, CLI OpenSpec, compatibilidade SDK/lockfile, POC charting, licenças, privacidade e migração. Nenhum teste executado nesta auditoria. Classificar falhas baseline separadamente; não declarar auditoria completa dinâmica.

## Atualização CNT-001

O [relatório de descoberta](cnt-001-baseline.md) atualiza esta fotografia inicial com revisões, inventário, cálculos, CLI, CI e matriz de regressão. A base permanece no mesmo SHA. Corrigimos duas premissas da leitura inicial. Lançamentos tem inclusão e consulta comprovadas no código, sem evidência de edição e exclusão de operações. A série Carteira é uma referência calibrada por proxies e não representa as capturas pessoais. O histórico já está implementado em main.

## Revisão posterior do CNT-001

A [revisão dos bloqueios](cnt-001-revisao.md) atualiza os resultados históricos acima. OpenSpec global e primeira carga Web com origens externas bloqueadas passaram. Android DEV e CI da revisão candidata seguem pendentes.
