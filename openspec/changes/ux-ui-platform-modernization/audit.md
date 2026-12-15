# Auditoria estática inicial — 2026-12-14
Base: main, arquivos consultados nesta conversa. Não houve execução Flutter nem inspeção visual.
- lib/design_system/cnt_app_shell.dart: sidebar fixa 240px; dois layouts via cntWide (900px documentado); seletor claro/escuro considera system como escuro; retorno com texto fixo desde Mar/20; IndexedStack/Offstage exige medição, não defeito comprovado.
- lib/theme.dart: brandEmerald como primary; positive em navegação e foco; fonte PlusJakartaSans repetida; separar semântica financeira e marca.
- lib/design_system/brand_mark.dart: SVGs existentes, geometria e descrição fixas; revisar variantes e semântica.
- lib/main.dart: themeMode ligado ao estado; checkDailyCapture no resume; preservar comportamento e verificar implementação atual.
- pubspec.yaml: fl_chart, PDF, archive, material_ui e fonte embarcada; avaliar sem assumir necessidade de migração.
- openspec/project.md: diretrizes de marca antiga e navegação conflitam com direção aprovada; reconciliar na mudança.
- openspec/specs/events-calendar-and-news/spec.md: preservar filtros, cache, links e regras de atualização; navegação atual fixa cinco destinos mobile.
Próxima etapa: inventariar todas as telas e componentes, capturar baseline com demo em Web e Android, testar viewport/tema/densidade/escala, teclado e leitor de tela; registrar evidência, severidade e reprodução. Não declarar auditoria completa até executar.

## Atualização CNT-001

O [baseline CNT-001](cnt-001-baseline.md) registra a comparação com main e o roteiro de regressão. A homologação das referências é visual. A validação em Flutter nas duas plataformas permanece aberta.

## Revisão posterior do CNT-001

A [revisão dos bloqueios](cnt-001-revisao.md) atualiza os resultados históricos acima. OpenSpec global e primeira carga Web com origens externas bloqueadas passaram. Android DEV e CI da revisão candidata seguem pendentes.
