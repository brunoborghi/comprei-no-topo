# CNT-001 — Descoberta técnica e baseline

14/12/2026 UTC · Revisão documental · **Aceite bloqueado**

## Revisões e método

| Referência Git SHA-256 | Commit inspecionado |
|---|---|
| `origin/main` e base comum | `d728b2a3895457a41ec3aa644ab3ca8c26faa20a0f0f47bdd95e21e2f9577e85` |
| `origin/codex/ux-ui-platform-modernization` | `eb7dbb6d8b11ea91a781451601188d2d9a8807ed4c54e9c16d80149ba5519c78` |

Clone novo de `brunoborghi/comprei-no-topo`. `git status -sb` limpo antes de criar `codex/cnt-001-baseline` na ponta da especificação. `git rev-parse origin/main HEAD`, `git merge-base origin/main HEAD`, `git rev-list --count origin/main..HEAD` e `git diff --name-status origin/main HEAD` confirmam a base auditada e 85 commits com 31 adições líquidas de arquivos (10 em assets/brand/v2, 21 na mudança). Refs reconfirmadas por `git ls-remote origin` ao encerrar. Mesmo código, lockfile, testes e CI. O PR da especificação ainda precisa de integração revisada antes de código.

Inventário por `git ls-files`, inspeção das fontes e contratos, leitura das sete specs, deltas, documentos e referências da mudança. Repetição da CLI em worktree destacada de main. Dados limitados à demo rotulada e fixtures dos testes. Sem serviços financeiros ao vivo, assinatura de distribuição ou publicação.

## Evidência de execução

| Comando e contexto | Resultado observado |
|---|---|
| `openspec --version` e `openspec validate ux-ui-platform-modernization --strict` | CLI @fission-ai/openspec 2.4.1 instalada em /tmp, telemetria desativada. Saída 0, mudança válida. |
| `openspec validate --all --strict` | Saída 1. Na especificação, 1 passou e 10 falharam. Na main, 0 passaram e 10 falharam. Mesmos 10 identificadores por comparação das listas ordenadas. As sete specs não têm seção Purpose. Os três demais casos estão detalhados em Mudanças concorrentes. |
| `cd worker && npm test` | Node 22.24.0 como na família 22 do CI, 10/10 passaram. No Node 24.22.3 do ambiente, saída 1. `node test/worker.test.mjs` isolou 9/10. No caso POST/GET em worker.test.mjs:37, o Proxy em :60 falha ao ler Request.url (Undici, campo privado #state) em logic.js:179. Incompatibilidade de execução do teste, sem evidência de falha da regra HTTP em produção. |
| `python3 tool/fetch_fii_extract.py --self-test` | Python 3.12.14, self-test ok. |
| `sha256sum /tmp/flutter.xz`, `flutter --version`, `flutter config --no-analytics --enable-web` | Checksum coincide com tool/build_web_release.sh. Flutter stable 3.50.3 (493b58a7f9) e Dart 3.14.3 em /tmp. Testes locais na worktree destacada de eb7dbb6. |
| `flutter pub get --enforce-lockfile` | Saída 0. 27 pacotes com versões mais recentes incompatíveis com as restrições atuais. |
| `flutter analyze --no-pub` | Saída 0, No issues found, 12,4 s. |
| `flutter test --no-pub --reporter expanded` | Saída 0, 73 testes passaram em 33 s. Avisos do carregador SVG para metadata e sodipodi:namedview. Conferir renderização. |
| `flutter test --no-pub --platform chrome --reporter expanded test/history_{web,analysis,widget,test}*.dart` | Chromium 156.0.8078.79 via CHROME_EXECUTABLE. Saída 0, 14 testes passaram em 20 s. Inclui armazenamento Web. Há sobreposição com a VM. Avisos de busca de Roboto externo sem sucesso, Helvetica sem suporte Unicode no PDF e mensagem de ciclo de vida descartada. Verificar offline e acentos no artefato final. |
| `flutter pub get --offline --enforce-lockfile` e `flutter test --coverage --no-pub --reporter expanded` | Segunda worktree no mesmo SHA. Primeira tentativa de testes bloqueada pelo sandbox ao abrir socket local. Repetição com permissão, saída 0, 73 testes passaram. |
| `bash tool/build_web_release.sh` | Saída 0, Flutter Web release local, base /, 77,3 s de compilação e 44 MiB em build/web. Verificação preliminar Wasm sinalizou avoid_double_and_int_checks em image 4.3.0, ifd_directory.dart:174 e 183. Sem aprovação Wasm ou publicação. |
| `flutter build apk --debug --split-per-abi` | Saída 1, No Android SDK found. Ambiente com OpenJDK 21, sem SDK, adb, plataforma ou licenças Android instaladas. Sem APK local, instalação, teste visual ou validação nativa. A worktree de execução permaneceu limpa. |

### Inicialização Web e recorte visual

Teste automatizado com Chromium headless e Playwright, build/web servido em localhost, perfis descartáveis, service workers bloqueados e sem atualização financeira. Resumo em 1440×960, 800×1000 e 390×844. Resultado específico da primeira carga sem cache.

- **Falha com origens externas bloqueadas.** Requisições de canvaskit.js e canvaskit.wasm para www.gstatic.com, falha de importação dinâmica, página branca e nenhuma chave de estado após 4,5 s. Mesmo com os arquivos do app acessíveis em localhost, a partida depende do renderer externo nessa configuração.
- **Controle diagnóstico.** Interceptar apenas esses pedidos de CanvasKit e responder com arquivos de build/web/canvaskit permitiu carregar a demo e persistir estado. As fontes externas continuaram bloqueadas. Observados sidebar em 1440 e cinco destinos inferiores em 800 e 390. Isso não aprova o gate offline. Reavaliar empacotamento local e fontes antes de homologar. Nenhum arquivo do build foi alterado.
- **Controle com recursos externos liberados.** Permitidos apenas localhost, www.gstatic.com e fonts.gstatic.com. Estado presente após 12 s. Os PNG das três larguras coincidiram por SHA-256 com os do controle local. Sem validação de outras rotas, tema claro ou experiência em aparelho.

### Cobertura medida

Contagem de linhas DA únicas por arquivo SF com pelo menos uma execução em coverage/lcov.info da VM. **4.688 de 5.992 (78,2%) nos 49 arquivos registrados**. Os nove ausentes incluem main, bindings de avisos, adaptadores Web e arquivos de exportação de módulos. Sem inferir cobertura global, de ramos, nativa ou do navegador.

| Trecho | Linhas atingidas | Prioridade de regressão |
|---|---|---|
| state.dart | 196/377 | addTransaction 0/27 (416–460), refresh 11/40 (511–570) e aporte 27/27 (461–496). Executar linhas não garante a correção das fórmulas. |
| pages/lancamentos.dart | 89/220 | Validação e envio em 435–462 com 0/16. |
| pages/config.dart | 82/176 | Fluxos de arquivo, colar e restaurar em 22–140 com 0/52. |
| storage_io.dart e history/storage_io.dart | 0/45 e 17/17 | O adaptador de histórico simulado não cobre estado geral, feed e avisos. |
| widgets.dart e design_system/cnt_chart_container.dart | 46/173 e 11/27 | Interações, alternativas acessíveis e estados do gráfico. |
| feed.dart e fii_cvm.dart | 331/484 e 163/263 | Priorizar falhas parciais, cache, redes medidas e cadastro. |

### CI já existente

Consultas GitHub Actions por SHA e evento push. Os jobs [151874179551](https://github.com/brunoborghi/comprei-no-topo/actions/runs/49351624160/job/151874179551) e [151841735414](https://github.com/brunoborghi/comprei-no-topo/actions/runs/49342607729/job/151841735414) retornados para main registram sucesso em dependências, analyze, test, Web e Android DEV. Os dois logs mostram checkout d728b2a, análise sem problemas, build/web e APKs debug. Na especificação o [job 152039701597](https://github.com/brunoborghi/comprei-no-topo/actions/runs/49397988556/job/152039701597) falhou sem etapas disponíveis na consulta e o log retornou 404 BlobNotFound. Causa indeterminada. Deploy Web ignorado nos três. Nenhuma reexecução remota solicitada.

- `.github/workflows/build.yml` atende push, PR (ref de merge) e acionamento manual. Inicializa Git SHA-256 e busca a ref pelo nome, portanto o resultado histórico não atesta o checkout local. Node 22 e Python 3.12 antecedem Java 17 e Flutter 3.50.3. Executa Worker, extrator, pub get, análise, testes, Web, APK DEV por ABI e validações APK/AAB com chave temporária. DEV admite chave estável separada. Gradle 9.5.0, AGP 9.3.1, Kotlin 2.4.20, Java alvo 17, desugaring, IDs com.compreinotopo.app e sufixo .dev.
- `worker.yml` filtra caminhos em PR e push na main, testa Worker/extrator e separa publicação com geração do extrato. Os dois deploys dependem de acionamento manual na main com opção explícita. Nenhum workflow executa OpenSpec, testes em Chrome, instalação em aparelho ou Design QA. O analyzer exclui android, web e build.

## Inventário e limites de responsabilidade

58 fontes Dart em lib, nove em pages e 13 em design_system. Os nomes abaixo omitem .dart. São 32 arquivos Android, oito Web, cinco do plugin local, seis do Worker, nove ferramentas e 62 ativos na branch.

| Caminhos | Responsabilidade e limite a preservar |
|---|---|
| main, state, models, format | Inicialização de hooks, carga assíncrona, splash, localização pt-BR, AppScope/InheritedNotifier, AppState/ChangeNotifier com cache invalidado em _changed, observação no resume. Snapshot mutável e conversão JSON. models importa Material e theme, bench importa rootBundle e analysis formata texto. Para Dart puro, projetar entradas independentes desses imports e da UI. |
| theme, widgets, empty_copy, design_system/{design_system,layout,brand_mark,cnt_theme,cnt_app_shell,cnt_navigation,cnt_asset_logo,cnt_chart_container,cnt_micro_charts,cnt_kpi_card,cnt_metric_pill,cnt_section_card,cnt_empty_state} | Paleta e ThemeExtension, componentes e estados vazios compartilhados. Sidebar 240 a partir de 900, gutters 16/28, IndexedStack e Eventos em Offstage ou rota. Medir custo de manter telas montadas. Tema salvo binário claro/escuro. |
| pages/{resumo,rentab,carteira,proventos,lancamentos,eventos,intelligence,config,config_live} | Sete áreas. RentabCard integra Resumo, IntelligenceCard abre análise por rota e Config incorpora controles de fontes e avisos. LineChart em resumo, rentab e micrográficos, PieChart em resumo, BarChart e matriz em proventos, pontos via Stack e Align em intelligence._Plot. Não duplicar o histórico nem a matriz. |
| storage, storage_io, storage_web | Estado v1 (settings + snapshot), feed e chaves de aviso em três arquivos com temporário/rename ou três chaves shared_preferences. Erro de leitura do estado pode provocar gravação da demo sobre o estado anterior (state:132–194). Cache inválido tem tratamento independente. |
| history/{history,record,analysis,export,storage,storage_io,storage_web} | Observation serializada com ID, UTC, dia local, zona, offset, origem, cópia e exceções. Registro v1 separado, controle de capacidade, comparação com versão lida e bloqueio. Web usa localStorage cnt_history_v1 e Web Locks. Android usa history.json em noBackupFilesDir via MainActivity, lock e rename. Backup JSON, seis CSV em ZIP e PDF locais. |
| quotes, bench, worker_config | Atualização explícita, Yahoo direto Android, Worker autenticado Web, um símbolo por pedido em lotes de seis, FX e timestamps. A cópia é descartada se a carteira mudar durante a consulta. Série mensal embarcada independente. |
| feed, events_projection, cvm_ipe, fii_cvm, issuer_map, news_rss, network_kind, links, text_fold, logos | Projeção local e deduplicação, ZIP/CSV IPE e FII, cadastro, RSS, busca normalizada, links externos e logos. Cache por origem, validação condicional, rede medida, demo e estados de erro. Worker opcional em Android para feed. |
| notices, notice_job, notice_router, notice_bind, notice_bind_io, notice_bind_stub, packages/cnt_notices | Workmanager 24 h e adiamento, permissão, plano local sem RSS, deduplicação, canais e navegação via plugin Dart/Kotlin. Stub Web. |
| worker/src/{index,logic,fii-extract}.js, worker/test/worker.test.mjs | Entrada, autenticação, limites e cache, rotas quote (900 s), news (3600 s), ipe, fii-extract e registro-fundo. Processar composição localmente. Símbolos individuais podem sair em consultas explícitas. Não enviar snapshots nem usar serviços para identidade de ativos. |
| tool | build_web_release.sh fixa versão e checksum. fetch_benchmarks, fetch_fii_extract, fetch_fii_issuers, fetch_issuer_map e fetch_logos coletam dados públicos. make_demo_snapshot e render_brand_assets geram ativos. shot.js auxilia capturas. Nesta auditoria, só usar o extrator no modo self-test. |

### Dependências e ativos

`pubspec.lock` tem 116 entradas, Dart >=3.14.3 <4 e Flutter >=3.47.0. Versões diretas resolvidas por finalidade:

- UI e localização — Flutter, flutter_localizations, material_ui 1.13.0, cupertino_icons 1.0.9, intl 0.20.3, fl_chart 1.3.2 e flutter_svg 2.6.0 (restrição any, risco de deriva ao resolver novamente).
- Arquivos e dados — path_provider 2.1.6, shared_preferences 2.5.6, file_picker 13.6.2, archive 3.6.1, pdf 3.12.0 e xml 6.6.1.
- Plataforma e rede — http 1.7.0, web 1.1.2, url_launcher 6.3.3, connectivity_plus 7.3.1, workmanager 0.9.3, flutter_local_notifications 19.5.0 e cnt_notices local 1.0.0. Testes e lint com flutter_test e flutter_lints 6.0.0. Sem troca de dependências.
- Inspeção Python dos JSON, mapa em logos.dart, XML e PNG (ElementTree e Pillow verify). Demo com 37 posições em oito classes, 39 operações, 144 proventos, 60 meses, nove eventos e seis notícias de exemplo. 37 arquivos mapeados sem diferenças de nomes (26 SVG e 11 PNG), 32 tickers da demo com chave direta e 11 entradas em issuer_map. Isso não comprova identidade, licença ou renderização. logoKeyFor atribui Nubank a renda fixa e BTC a cripto sem chave direta. Validar também Previdência, Tesouro e colisões de mercado. O script de coleta não assegura manifesto durável.
- Cinco arquivos Plus Jakarta Sans. A v2 adiciona oito SVG, tokens e README sem integração explícita do subdiretório em pubspec. Licenças e variantes IBM Plex Sans, Lucide e marcas permanecem pendentes.

## Paridade financeira e disponibilidade

| Domínio | Evidência no código | Risco e decisão necessária |
|---|---|---|
| NAV, COST, PNL_U, WEIGHT, TARGET, TOP | models:174–226 e state:219–325. Saldo em renda fixa/previdência, demais quantidade × preço com fallback para valor de mercado ou saldo. USD multiplicado pelo FX. Ativas em ordem decrescente se quantidade ausente ou >1e-9 e valor >0,009. Custo por preço médio, senão inferido por variação >−99% ou igual ao valor. Peso sobre total positivo. | Observation propaga nulo se faltar valor, enquanto a posição corrente pode valer zero. FX de abertura pode ser inferido dos totais Stocks ou assumir 5,4. Não declarar custo inferido, FX padrão ou PNL como medidos. Distinguir classTargets de idealPercent. HHI e exposição direta exigem universo definido. |
| Retornos | Variação = (preço/médio − 1) × 100. Retorno do snapshot ajustado pela diferença preço−refPrice sobre médio. Sem retorno usa variação. Classe ajusta retorno de origem pela mudança da variação ou pondera por custo. Carteira pondera apenas retornos disponíveis, com fallback zero. | state:289–323 e history/record distinguem falta de retorno de modos diferentes. Definir N/D, base e arredondamento antes da extração. doubles atuais não garantem precisão decimal. |
| Aporte, FLOW, FEES, PNL_R | state:366–496. Compras recalculam média, vendas reduzem até zero, saldo varia em dinheiro. Série mensal acumula compras menos vendas ao FX atual. Sugestão distribui até oito déficits sobre patrimônio após aporte, limita ao orçamento, arredonda ações BR para baixo e admite fração USD/cripto. | Txn não separa fluxos externos, tributos e taxas. Identificação só por ticker pode misturar classes. Verificar venda excedente, retroatividade e saldo zero elegível sem quantidade. Não inferir resultado realizado líquido nem aportes externos. |
| INC, INC_PENDING, médias, crescimento, DY e YoC | state:329–364 usa até 12 registros mensais não futuros e divide por 12 mesmo com lacunas. Dividend.paid usa prefixo pago. proventos:46–51 e 211 soma líquidos e exibe BRL sem conversão individual. history/analysis agrupa pagos por moeda. | Na demo, agrupar netAmount por mês de payDate em 2026 com Decimal e tolerância de meio centavo reproduz 12/12 totais incluindo pendentes e 11/12 só com pagos. Dezembro contém 12 pendentes. Histórico agregado não garante recebimento. Exigir cobertura, moeda, data, ajustes unitários e denominadores positivos. DY e YoC de carteira precisam de numeradores e bases elegíveis, sem média simples. |
| BENCH, variação patrimonial, contribuição | bench e rentab usam 83 meses de fev/2020 a dez/2026. tool/fetch_benchmarks.py:93–115 gera Carteira por proxies de classes e alfa calibrado. officialReturn usa o último ponto ou ponderação local. history/analysis compara totais por razão menos um, incluindo fluxos e FX. Índices usam razão de fatores de fins de mês contíguos, válidos e cobertos. Contribuição limita-se a pares únicos sem operação e com quantidade constante. | Nunca usar a curva de referência como histórico pessoal. Uma observação não produz evolução. Manter indisponibilidade com lacunas. As capturas atuais não garantem avaliações pré/pós-fluxo para TWR, fluxos datados para XIRR ou retornos diários alinhados para risco. |
| P1/P2 e Focus | Há índices mensais, operações e observações esparsas. Não há adaptador Focus entre as fontes inventariadas. | Aprovar calendário, janelas, inflação realizada, critérios amostrais, versionamento e premissas. Não interpolar risco, volatilidade, correlação, beta, Sharpe ou drawdown. Separar recebido, anunciado e cenário. Validar endpoint público, horizonte e publicação Focus antes de uso, sem composição em pedidos. |

### Riscos de integridade e privacidade a testar antes de mudanças

1. `state.dart:_changed` dispara save sem aguardar. `notice_bind_io:runScheduledNoticeCheck` lê o estado, pode aguardar rede e regrava todo o JSON. Temporário compartilhado em storage_io sem o lock do histórico. Simular alteração concorrente e falha de disco com dados descartáveis. Perda de atualização é risco estático, não incidente observado.
2. `settings` inclui credencial local fora de Snapshot. Importação troca workerUrl e conserva credencial. Revisar vínculo entre destino confiável e credencial antes de usar uma URL importada. MainActivity isola histórico em noBackupFilesDir, mas o manifesto principal não explicita exclusão do estado comum do backup Android. Verificar manifesto final, política de backup e destino de arquivos. docs/portfolio-history.md explicita que os arquivos históricos não são criptografados.
3. `config.dart` copia JSON em falha do seletor e por ação direta. `intelligence.dart:115–156` exporta o acervo, inclusive registros fora do filtro. Cobrir os dois caminhos com confirmação e máscara. O teste history_privacy examina strings no código, sem demonstrar isolamento em execução. A separação demo/local no resumo também não distingue duas carteiras locais sucessivas.
4. Captura automática na carga e no retorno pode ficar pendente até refresh explícito. Cotação e FX exigidos no ciclo têm janela de 15 min. Ativo sem fonte é exceção e fora de negociação pode tornar o total indisponível. Preservar manual independente, dia local, controle de concorrência e imutabilidade. Em history.dart, restore combina registros novos, mas não importa diretamente automaticDays do backup. Testar restauração após exclusão da única captura automática do dia.

## Reconciliação OpenSpec

Contagem dos títulos Requirement/Scenario em openspec/specs e nos sete deltas. Baseline com 54 requisitos e 133 cenários. Mudança com 32 requisitos e 45 cenários, **todos ADDED**, sem MODIFIED ou REMOVED. A validação isolada não resolve contradições entre capacidades. Encaminhamentos abaixo são propostas para revisão, sem arquivar ou reescrever nenhuma spec.

| Capacidade vigente (requisitos/cenários) | Relação com os deltas e encaminhamento |
|---|---|
| design-system-and-branding (13/33) | design-system (6/11), visual-identity (2/2) e accessibility (3/4) coexistiriam com marca Pico, navy/esmeralda, fonte Jakarta, tema escuro inicial, raios e breakpoint único obrigatórios. Consolidar por MODIFIED nos títulos originais ou aprovar remoção explícita com substituição. Conservar nome, IDs, splash, tabulares, contraste, estados vazios e erros literais. Atualizar project.md no arquivamento. |
| portfolio-overview (6/14) | portfolio-overview (9/14) e adaptive-navigation (3/4) acrescentam layouts, máscara, posições, inteligência e destinos. Modificar Shell responsivo, Theme e posição fixa de Próximos eventos. Hoje IntelligenceCard já fica entre KPIs e eventos (resumo:41–46). Definir regra dos presets e preservar acesso à agenda e metas mesmo com widget oculto. |
| events-calendar-and-news (17/59) | events-calendar-and-news (4/4) adiciona filtros, unificação, relevância e Focus. Modificar Shell desktop e celular em conjunto com overview. Manter ?tab=0..4 como Resumo, Carteira, Proventos, Lançamentos, Config e ?view=eventos. Não indexar pela nova ordem. Preservar recortes, links, cache, notificações e exclusão de cripto do RSS. |
| benchmarks-and-charts (3/7) | benchmarks-and-charts (5/6) acrescenta POC, interação e privacidade. Manter FL Chart, janelas, alternância e fallback até ADR. Separar referência de observações e reconciliar histórico antes de substituir blocos. |
| holdings-and-rebalancing (5/5) | Sem delta próprio. Mover ou referenciar posições descritas em overview. Modificar Logos, pois a regra atual exige BTC para toda cripto e colide com identidade confiável. Manter agrupamento, saldos, metas e aporte. |
| dividends-and-income (4/4) | Sem delta próprio para HFR-03. Preservar série mensal, itens e metas. Especificar competência, pagamento, cobertura e zero versus N/D antes de associar matriz e indicadores ao catálogo. |
| transactions-and-import (6/11) | Sem delta próprio para HFT-03/HFS-03. Preservar adição, filtros e substituição do snapshot confirmado. Formalizar prévia, cancelamento, conflitos, cópia, fluxos externos e eventuais campos novos. Separar backup corrente da mesclagem do histórico. |

### Mudanças concorrentes

- **portfolio-intelligence-history** já tem implementação em main. Preservar portfolio-history (8/21) e restaurar nos MODIFIED os cenários Goal progress, Benchmark file present e Benchmark file missing or invalid. Conservar também alternância, janelas e fallback no texto normativo. Integrated portfolio intelligence navigation aparece em MODIFIED sem título correspondente na base, candidato a ADDED.
- **add-brand-identity-and-design-system** existe ativa e arquivada. `git diff --no-index --stat` entre diretórios aponta diferença só em tasks.md. A marca já está na base. Não reaplicar o ADDED duplicado nem editar o arquivo histórico.
- **render-publication-pipeline** usa títulos singulares de requisito no nível de seção. Converter em deltas válidos em revisão separada. Preservar gates de publicação. Nenhuma alteração operacional neste pacote.
- A proposta exclui alteração de cálculos e analytics. Distinguir telemetria proibida do motor financeiro local aprovado e explicitar paridade versus novas fórmulas em deltas próprios antes de alterar domínio ou schema. As referências finais HFD-04, HFP-03, HFI-03, HFR-03, HFT-03, HFE-03 e HFS-03 substituem pendências visuais antigas. HFD-02 mantém o contrato transversal. Validação técnica continua aberta.

## Matriz de regressão por funcionalidade

Nomes de arquivos em test/ sem o sufixo _test.dart. A coluna de testes identifica evidência parcial por leitura. A última coluna é o roteiro pendente em Web e Android DEV, com demo ou fixtures sintéticas isoladas. Nenhuma linha representa aprovação de ponta a ponta.

| Área e contrato preservado | Testes relacionados | Caso de regressão e resultado esperado |
|---|---|---|
| Inicialização, erro e demo | demo_snapshot, design_system, events_feed | Perfil limpo, blob corrompido e cache inválido em separado. Abrir demo identificada, informar substituição, preservar histórico e não buscar rede ao abrir. |
| Shell, tema, navegação | design_system, eventos_page | Em 899/900 e após mudança em 599/600/1023/1024, abrir cada link legado, avançar, voltar e redimensionar. Conservar destino, scroll, filtros e tema explícito após reinício. |
| Marca e acessibilidade | design_system, empty_state | Ambos os temas, teclado, foco, TalkBack e texto ampliado. Medir contraste 4,5:1 e 3:1 aplicável, valores tabulares, sinal além da cor, erros literais e títulos claros legíveis. Faltam goldens das sete áreas. |
| Resumo HFD-04 | design_system, eventos_page, history_widget | Conferir Top 5, total, duas metas, alocação, investimento líquido, atalho de agenda e até três próximos ativos. Comparar informação com e sem histórico e benchmark. |
| Carteira HFP-03 | empty_state, design_system, demo_snapshot | Agrupar oito classes e desconhecida, filtrar nome/ticker, abrir detalhe e voltar. Testar saldo, Tesouro, USD, preço médio diferente da cotação, quantidades nulas/zeradas e mínimo de um centavo. |
| Aporte e metas | Sem suíte dedicada | Nove déficits, orçamento reduzido, BR inteiro e fração USD. Máximo oito sugestões, soma dentro do orçamento e nenhuma ordem. Alterar três metas e conferir após reinício. |
| Logos | design_system cobre marca geral | Offline, conferir ticker mapeado, inválido, ambíguo, renda fixa de outro emissor e cripto não BTC. Expor falsos positivos atuais, exigir fallback neutro na v2 e nenhuma busca. |
| Benchmark e gráficos | empty_state, history_analysis | Alternar CDI/IPCA/IFIX/IBOV/IVVB11, janelas 12/36/60/tudo, desligar todas e restaurar. Arquivo ausente deve manter abertura e fallback. Verificar séries curtas e datas incompletas. |
| Inteligência HFI-03 | history, history_widget, history_analysis | Zero, uma e duas capturas, janelas 1/3/6/12/tudo, pares fora de ordem e de origens distintas. Plotar só pontos reais. Não atribuir a retorno um aumento causado por fluxo. |
| Captura e durabilidade | history, history_io, history_web | Manual e automática no mesmo dia, meia-noite, mudança de fuso, FX vencido, mercado fechado, duas abas, cota cheia e escrita interrompida. Respeitar uma automática/dia e preservar versão anterior. Canal Android simulado não cobre reinício físico. |
| Backup do histórico | history, history_privacy, history_analysis, history_widget | JSON com IDs novos, iguais e conflitantes, prévia obsoleta e cancelamento. Preservar destino, excluir só após confirmação. Verificar seis CSV, caracteres de fórmula e PDF local. |
| Proventos HFR-03 | demo_snapshot, empty_state, events_feed | Conferir ano/mês, média, meta, filtros por ticker/tipo/status, ordem de pagamento, USD, lacuna, pendente e zero confirmado. Conferir por item, sem somar itens à série mensal. |
| Lançamentos HFT-03 | empty_state, demo_snapshot | Compra adicional, novo ticker, venda parcial e excedente, classe de saldo, entrada inválida e moeda. Validar média, piso zero, totais filtrados, ordem decrescente e origem. Só inclusão e consulta identificadas, sem evidência de CRUD completo. |
| Eventos HFE-03 | eventos_page, events_feed, live_features | Virada de data em São Paulo, 14 dias recentes, data com/pagamento offline, deduplicação, classe sem protocolo, links e filtros. Conservar cache em erro e abrir somente URLs presentes. |
| CVM e notícias | events_feed, live_features, Worker e self-test | Edital versus ata, maior versão por competência, vacância/trimestre, cadastro ambíguo, Wi-Fi/móvel e 304. Verificar oito maiores elegíveis, três em paralelo, restante sob demanda, exclusão de cripto e de inativos. |
| Cotações e Worker | live_features, history, worker.test.mjs | Simular Web sem URL, sem credencial, 401/429 e sucesso parcial, Android direto e troca de carteira durante lote. Manter preço anterior em falha, símbolo único, sem carteira ou credencial em URL. |
| Avisos Android | live_features, empty_state | Negar/revogar permissão, janela silenciosa, datas após 08h, três itens mais resumo, prefixo demo, deduplicação, tela bloqueada privada e toque na Agenda/Documentos. Sem RSS em segundo plano nem push Web. |
| Configurações HFS-03 | demo_snapshot, live_features, events_feed | JSON por arquivo/colar e exportar/copiar, inválido sem positions, restaurar/cancelar demo. Preservar campos, preferências e histórico, invalidar feed e chaves de avisos ao substituir, nunca exportar segredo local. |
| Privacidade transversal | history_privacy e live_features parciais | Inspecionar rede, arquivos, clipboard e semântica com fixtures isoladas. Na v2, verificar primeiro frame, tooltips, geometria e relatório mascarado, cancelamento sem saída, confirmação por exportação real. |

## Decisão e PR proposto

**Não iniciar CNT-002.** Para reavaliar, resolver os gates vermelhos e ausentes, identificar a falha de CI da especificação e confirmar execução verde na revisão candidata. Submeter a reconciliação e a integração da especificação ao mantenedor. A aprovação visual não dispensa baseline visual com demo nas duas plataformas. A POC e o ADR final pertencem a CNT-002 e não foram executados.

PR local sugerido **docs(openspec): registrar descoberta e baseline CNT-001**, de `codex/cnt-001-baseline` para `codex/ux-ui-platform-modernization`. Revisar este relatório, ponteiros nas auditorias e readiness, e subdivisão do checklist. Rollback por reversão apenas do commit documental. Nenhuma mudança em código, contratos normativos, dados, dependências ou CI.

## Revisão posterior do CNT-001

A [revisão dos bloqueios](cnt-001-revisao.md) atualiza os resultados históricos acima. OpenSpec global e primeira carga Web com origens externas bloqueadas passaram. Android DEV e CI da revisão candidata seguem pendentes.
