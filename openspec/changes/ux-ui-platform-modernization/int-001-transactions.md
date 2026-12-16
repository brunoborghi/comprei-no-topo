# INT-001 — transactions
Homologação 2026-12-16. Baseline de referência 133518b48a19888e8eafd736a9ca459fbaa3ff2da3e56b910aaa3f9bf11f24eb (CI 49724527999 verde). Branch planejada codex/int-001-transactions. Pode iniciar após merge documental e CI da base.
## Contrato
Evoluir Txn/Snapshot; identidade persistente, tipo compra/venda/aporte/retirada/renda/custo, data civil, moeda, valores e quantidade condicionais, origem e cobertura. Campos desconhecidos nullable; zero só evidenciado. Não duplicar Dividend como renda. Mutação por ID com validação, confirmação na UI, recálculo e persistência atômica; falha preserva estado. Migração determinística idempotente preserva posições legadas e não inventa fluxos. Adapter analytics distingue fluxos externos; não implementar TWR/XIRR.
## Ownership
lib/models.dart, lib/state.dart, lib/storage*.dart, lib/analytics/adapter.dart; testes exclusivos test/integration_contracts/transactions/.
## Aceite
roundtrip legado, IDs estáveis, duplicatas, edição/exclusão, compra/venda não aporte, moeda, custos desconhecidos, rollback e reconciliação. Format, analyze, flutter test, Web release, Android DEV, OpenSpec strict; evidência por SHA. Sem dados reais, sync, deploy, merge automático ou dependências não aprovadas.
## Prompt Codex
Leia AGENTS.md, openspec/AGENTS.md, technical-integration-plan.md, este documento, cnt-007.md e relatórios 008–014. Confirme baseline e dependências; inventarie assinaturas e persistência real antes de alterar. Proponha interfaces Dart e schema compatíveis com código existente; não trate nomes conceituais como APIs já existentes. Implemente exclusivamente INT-001 em worktree isolada, respeite ownership e preserve interfaces legadas. Teste migração/rollback e casos de aceite; reporte comandos, resultados, arquivos, riscos e abra PR independente para main. Se contrato compartilhado exigir mudança fora do ownership, pare e registre. Sem merge/deploy.
