# VCX-005A — verificação prévia do Dashboard

Implementação bloqueada pelas duas dependências de [VDR-01](../../openspec/changes/ux-ui-platform-modernization/vcx-001/ownership.md). A homologação visual continua válida.

- `main` e `codex/vcx-005a-dashboard` coincidiam em `f859cfa37ec28c1518bf529ad60aabbc1f53bf94faca585c6d51248279e5c67e`. A atualização com `git merge --ff-only origin/main` não exigiu novos commits. Na consulta inicial, Build and Validate 464 a 471 estavam em andamento.
- `codex/int-002-preferences` e `codex/int-004-market-data` apontavam para `df58d245b2c835dfc8e1dc15490d3d89628c7c6354293f2aa6761b8e9311a697`. Os sete commits exclusivos alteram somente cinco documentos OpenSpec.
- **INT-002**. O editor existente não comprova a integração de preferências versionadas. O diff entre os SHAs está vazio para `lib/pages/dashboard/layout.dart`, `lib/state.dart` e `lib/storage*.dart`. Faltam os testes de contrato em `test/integration_contracts/preferences/`.
- **INT-004**. A baseline não contém `lib/market_data/`. Falta a fonte integrada para distinguir pesquisa diária e boletim semanal Focus, com horizonte, validade e cobertura.

OpenSpec 2.4.1 validou `ux-ui-platform-modernization --strict`. Sem SDK Flutter local. Formatação, análise, testes Flutter, builds Web release e Android DEV, capturas, acessibilidade e revisão individual dos goldens permanecem pendentes.

## Retomada

Após integração das duas dependências e CI verde, atualizar a branch preservando o histórico e registrar o novo SHA antes de capturar o estado inicial. Repetir a mesma massa sintética antes e depois em 390, 800 e 1440 dp, ambos os temas, máscara ligada e desligada, texto a 100% e 200%, com vazio, N/D, parcial e zero. Com máscara ligada, verificar a árvore protegida sem construir dados financeiros. Conferir AA, alvos de 48 dp, teclado, foco, semântica, overflow, os 11 widgets, três presets, layouts locais e edição.
