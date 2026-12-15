# Preparação técnica — 2026-12-14
## Evidência inicial
Leitura de main: pubspec.yaml declara Dart ^3.14.3, material_ui ^1.1.0, fl_chart ^1.3.2, flutter_svg any, shared_preferences, assets/logos/, assets/issuer_map.json e PlusJakartaSans. main.dart usa AppScope/AppState, MaterialApp, CntAppShell e checkDailyCapture no resume. quotes.dart usa Worker autenticado Web e Yahoo direto Android, lotes de seis, FX e timestamps. AGENTS exige discovery antes código, offline logos, um Flutter Web/Android. Inventário parcial, não execução.
## Sequência proposta
0. Fixar SHA main, inventariar lib/test/assets/specs/workflows, mudanças concorrentes de histórico; reconciliar deltas ADDED/MODIFIED/REMOVED, validar OpenSpec e baseline analyze/test/build com demo. Registrar evidências e falhas preexistentes.
1. POC FL Chart vs Graphic conforme charting-evaluation.md; ADR final aprovado. Validar licenças IBM Plex Sans/Lucide/logos e dependências, sem upgrade indiscriminado.
2. Fundação: tokens semânticos, identidade, Asset Identity offline (reusar issuer_map/logos; chave mercado+instrumento, emissor quando confiável; fallback), galeria DEV, navegação e Privacy Guard. Testar tema/escala/teclado/links/mascara antes render.
3. Analytics Engine puro Dart: resultados tipados com unidade, período, moeda, fonte, versão, cobertura, status e ressalvas; adaptadores de dados existentes; fixtures sintéticas, reconciliação de P0, sem mudar snapshots imutáveis. P1/P2 condicionados a cobertura e metodologia. Focus adaptador público cache local, validar fonte oficial, sem carteira em requisições.
4. Componentes financeiros e charts P0, heatmap sequencial/divergente, Data Grid, Drilldown, Methodology Inspector. Integrar Dashboard/Carteira/Proventos/Configurações, depois Inteligência/Lançamentos/Eventos. Preservar CRUD, import/export, histórico e navegação; implementar em incrementos com testes.
5. P1/P2 por catálogo, sem inventar histórico; Design QA sete telas, ambos temas e três viewports, estados, offline, privacidade, regressão, Web/Android DEV. PR para revisão, sem merge/deploy/release.
## Gates e decisões abertas
POC/ADR final, inventário e cobertura, fórmulas e tratamento de lacunas, licença/origem dos logos existentes e cobertura de instrumentos novos, fonte Focus, estratégia de integração com histórico. Proposta técnica: catálogo offline existente como padrão, sem novo provider remoto; dimensões 24/32/40 dp conforme contexto, validar visual e fallback. Não coletar dados financeiros ou credenciais. Não executar migração destrutiva. Preparação não autoriza implementação automática; mantenedor revisa decisões e plano.

## Technical Readiness Review — aprovado 2026-12-14
Implementação incremental; logos offline; analytics Dart puro; quality gates strict por pacote; PRs pequenos. Auditoria estática inicial em technical-audit.md e plano CNT-001–016 em codex-execution-plan.md. Baseline dinâmico, reconciliação integral, POC/ADR e testes pendentes; não iniciar implementação funcional antes dos gates.

## Atualização CNT-001

**Aceite bloqueado.** Conferir [comandos, riscos e reconciliação](cnt-001-baseline.md). A validação estrita da mudança isolada passou. O conjunto reproduz as dez falhas da main, e o job de build da branch de especificação falhou sem log recuperável. O baseline local passou em análise, testes e compilação Web. A primeira carga Web com origens externas bloqueadas falhou e o SDK Android está ausente. Revisar os deltas conflitantes e comprovar os gates pendentes antes de liberar CNT-002. Sem autorização de implementação ou publicação.

## Revisão posterior do CNT-001

A [revisão dos bloqueios](cnt-001-revisao.md) atualiza os resultados históricos acima. OpenSpec global e primeira carga Web com origens externas bloqueadas passaram. Android DEV e CI da revisão candidata seguem pendentes.
