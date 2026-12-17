# INT-003 — data-lifecycle
Homologação 2026-12-16. Baseline de referência 133518b48a19888e8eafd736a9ca459fbaa3ff2da3e56b910aaa3f9bf11f24eb (CI 49724527999 verde). Branch planejada codex/int-003-data-lifecycle. Bloqueada até integração e CI das dependências; atualizar branch antes de iniciar.
## Contrato
Contrato preview(raw, mode) sem mutação, resultado com versão, erros, duplicatas, conflitos e resumo protegido; commit somente após confirmação vinculada à revisão do estado e conteúdo. Modos distintos mergeHistory/replacePortfolio/restoreBackup; política explícita por coleção, preservar dados não abrangidos. Escrita atômica e rollback; export consentido mesmo clipboard; excluir tokens/segredos. Compatibilidade legado e backup versionado.
## Ownership
lib/state.dart, lib/storage*.dart, lib/privacy_export.dart, lib/history/storage*.dart; coordenar config/lancamentos após INT-001/002; test/integration_contracts/lifecycle/.
## Aceite
preview sem mutação, cancelamento, conflito, versão inválida, revisão obsoleta, roundtrip, falha de escrita e consentimento. Format, analyze, flutter test, Web release, Android DEV, OpenSpec strict; evidência por SHA. Sem dados reais, sync, deploy, merge automático ou dependências não aprovadas.
## Prompt Codex
Leia AGENTS.md, openspec/AGENTS.md, technical-integration-plan.md, este documento, cnt-007.md e relatórios 008–014. Confirme baseline e dependências; inventarie assinaturas e persistência real antes de alterar. Proponha interfaces Dart e schema compatíveis com código existente; não trate nomes conceituais como APIs já existentes. Implemente exclusivamente INT-003 em worktree isolada, respeite ownership e preserve interfaces legadas. Teste migração/rollback e casos de aceite; reporte comandos, resultados, arquivos, riscos e abra PR independente para main. Se contrato compartilhado exigir mudança fora do ownership, pare e registre. Sem merge/deploy.
