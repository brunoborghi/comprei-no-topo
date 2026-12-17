# INT-002 — preferences
Homologação 2026-12-16. Baseline de referência 133518b48a19888e8eafd736a9ca459fbaa3ff2da3e56b910aaa3f9bf11f24eb (CI 49724527999 verde). Branch planejada codex/int-002-preferences. Bloqueada até integração e CI das dependências; atualizar branch antes de iniciar.
## Contrato
Contrato tipado central versionado, defaults compatíveis, tema/densidade/benchmark/janela/bruto-líquido/escala/privacidade/acessibilidade/layouts. Preferências efetivas observáveis via AppState; validar valores, persistir antes de confirmar, migração idempotente. Preservar presets imutáveis e layouts custom; reset explícito por escopo. Não armazenar segredo em preferências exportáveis; manter PrivacyGuard fail-closed.
## Ownership
lib/state.dart, lib/storage*.dart, lib/pages/dashboard/layout.dart e adaptadores de consumidores após INT-001; test/integration_contracts/preferences/.
## Aceite
reinício, migração, mudança reativa, reset, layout inválido, máscara, falha de escrita, controles sem suporte não expostos. Format, analyze, flutter test, Web release, Android DEV, OpenSpec strict; evidência por SHA. Sem dados reais, sync, deploy, merge automático ou dependências não aprovadas.
## Prompt Codex
Leia AGENTS.md, openspec/AGENTS.md, technical-integration-plan.md, este documento, cnt-007.md e relatórios 008–014. Confirme baseline e dependências; inventarie assinaturas e persistência real antes de alterar. Proponha interfaces Dart e schema compatíveis com código existente; não trate nomes conceituais como APIs já existentes. Implemente exclusivamente INT-002 em worktree isolada, respeite ownership e preserve interfaces legadas. Teste migração/rollback e casos de aceite; reporte comandos, resultados, arquivos, riscos e abra PR independente para main. Se contrato compartilhado exigir mudança fora do ownership, pare e registre. Sem merge/deploy.

## Entrega INT-002

Base integrada 3fc24ee11b48719e53b007ea0bee114b2c6349e93ba2d717723e178ca1d9b957 (#35 e #36). Antes das edições, [487](https://github.com/brunoborghi/comprei-no-topo/actions/runs/50010262427) e [488](https://github.com/brunoborghi/comprei-no-topo/actions/runs/50010420661) concluíram com sucesso. Código e testes em 502e2d0c49fbbf07c7272b32c218f24c8f1f12ce4e9bfbb04137419bbf7fc7ad. Resultados finais e links na PR.

### Consumo

Importe `package:comprei_no_topo/state.dart`. Em build, use `final st = AppScope.of(context);` e leia `st.preferences` a cada notificação. O registro contém `local`, `layouts` e a própria `privacy` efetiva. O shell continua dono do cabeçalho, do logo e da máscara. Monte conteúdo financeiro apenas no callback de `st.privacy.present`.

```dart
Future<void> configurar(AppState st) async {
  if (!st.canEditPreferences) throw StateError('Versão incompatível');
  await st.updatePreferences((p) => p.copyWith(
    benchmark: ReferenceIndex.cdi,
    window: AnalysisWindow.year,
    income: IncomeBasis.net,
    matrix: MatrixScale.global,
  ));
}

Future<void> restaurarAnalises(AppState st) =>
    st.resetPreferences(PreferenceScope.analysis);
```

Trate a exceção na UI e mantenha o rascunho até o Future concluir. A transformação síncrona recebe o último valor confirmado na fila de save e mutações INT-001. Em falha a leitura continua retornando o valor anterior e `preferenceError` sinaliza a falha. Para o seletor legado existe `setTheme(ThemeMode)` com retorno void. Para confirmação assíncrona use `updatePreferences`. Para privacidade use exclusivamente `await st.setMasked(true)` ou false, bloqueie durante `changingPrivacy` e confira `privacyError`. Ocultar é imediato. Revelar exige sucesso. Uma falha de escrita não garante que a próxima inicialização encontre o novo valor.

### INT-003 e armazenamento

- O envelope local v1 mantém settings.theme para leitores antigos. `LocalPreferences.fromSettings(settings)` converte o tema legado em memória. A próxima gravação escreve settings.preferences v1 via `toJson()`. Versão desconhecida ou campo inválido mantém o bloco original em gravações da carteira e desabilita edição local. Não apague nem substitua as configurações ao importar Snapshot.
- Para prévia de backup leia apenas `st.preferences.local.toJson()` e valide com `LocalPreferences.fromSettings({'preferences': bloco})`. O exportJson atual continua exclusivo de Snapshot. Nunca exporte o envelope local, workerToken ou a chave de privacidade. Layouts são locais. A API não promete atomicidade entre carteira, layouts e máscara. INT-003 deve coordenar a restauração sem escrever as chaves em paralelo.
- Mantenha `cnt_dashboard_layouts` com codec Layouts v1/v2 e `cnt_privacy_mask_v1` com PrivacyGuard. Não há nova chave, login, rede, alteração de feed ou de Focus. Para rollback reverta os commits da PR. O leitor antigo entende tema e layouts, mas pode descartar o bloco novo ao salvar.

### Adaptadores VCX-005A–G

Sequência abaixo por destino do shell. Os filtros de sessão têm precedência em sua tela. Nenhum novo controle foi exposto.

| Destino | Exemplo de integração |
| --- | --- |
| A · Início | Leia `st.preferences.layouts.current`. Passe `st.preferences.layouts` a DashboardEditor e, se o resultado não for nulo, use `await st.setLayouts(resultado)`. O reset dashboard reativa Executivo e mantém personalizados. A série escolhida em `local.benchmark` vem primeiro se disponível, sem recalcular retornos. |
| B · Carteira | Use `st.preferences.local.density` para reflow. Preserve cnt_portfolio_columns_v1 e os alvos de toque. |
| C · Análises | Use `st.preferences.local.window.months ?? 0` no histórico. Zero significa tudo. Em Início o fallback é 12 meses. |
| D · Proventos | Use `st.preferences.local.income == IncomeBasis.gross` e `st.preferences.local.matrix == MatrixScale.row`. Defaults líquido e global. |
| E · Eventos | Use `MediaQuery.disableAnimationsOf(context)` e mantenha o segmento ao mascarar. Uma mudança de preferência não dispara refresh de Focus. |
| F · Lançamentos | Use `st.privacy.present` antes de construir detalhes. Mantenha createTransaction, editTransaction e deleteTransaction para mutações. |
| G · Configurações | Use `await st.updatePreferences((p) => p.copyWith(reduceMotion: true, textScale: 1.25))`. Escala mínima finita de 1 a 2, sem reduzir a escala maior do sistema. Escopos de reset appearance, accessibility, analysis, dashboard e privacy. |

Tema padrão do sistema, densidade padrão, movimento conforme plataforma e nenhum benchmark prioritário. O app adapta ThemeData e MediaQuery. A preferência de movimento só afeta animações que respeitam esse sinal e a transição de tema. Adoção visual completa e homologação em dispositivo continuam nas etapas VCX.
