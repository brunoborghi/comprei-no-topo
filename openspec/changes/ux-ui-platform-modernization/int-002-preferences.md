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
