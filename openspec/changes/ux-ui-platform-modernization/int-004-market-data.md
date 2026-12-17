# INT-004 — market-data
Homologação 2026-12-16. Baseline de referência 133518b48a19888e8eafd736a9ca459fbaa3ff2da3e56b910aaa3f9bf11f24eb (CI 49724527999 verde). Branch planejada codex/int-004-market-data. Pode iniciar após merge documental e CI da base.
## Contrato
Módulo novo lib/market_data/ com modelos de observação pública, fonte, série, referência, horizonte, publicação, coleta, validade e cobertura; cache stale explícito, timeout e fallback offline. Distinguir pesquisa diária Focus, boletim semanal, expectativa e realizado. Classificação setorial com fonte/licença e N/D; relevância local explicável. Requests apenas parâmetros públicos, nunca carteira. Reutilizar worker/fontes existentes após auditoria; sem novos serviços pagos. Integração de state/worker/pages reservada ao integrador.
## Ownership
lib/market_data/ e test/integration_contracts/market_data/ exclusivos; demais arquivos somente leitura na fase paralela.
## Aceite
cache válido/stale/ausente, timeout, fonte/horizonte, classificação desconhecida, interceptação payload sem carteira, distinção Focus diário/semanal. Format, analyze, flutter test, Web release, Android DEV, OpenSpec strict; evidência por SHA. Sem dados reais, sync, deploy, merge automático ou dependências não aprovadas.
## Prompt Codex
Leia AGENTS.md, openspec/AGENTS.md, technical-integration-plan.md, este documento, cnt-007.md e relatórios 008–014. Confirme baseline e dependências; inventarie assinaturas e persistência real antes de alterar. Proponha interfaces Dart e schema compatíveis com código existente; não trate nomes conceituais como APIs já existentes. Implemente exclusivamente INT-004 em worktree isolada, respeite ownership e preserve interfaces legadas. Teste migração/rollback e casos de aceite; reporte comandos, resultados, arquivos, riscos e abra PR independente para main. Se contrato compartilhado exigir mudança fora do ownership, pare e registre. Sem merge/deploy.
