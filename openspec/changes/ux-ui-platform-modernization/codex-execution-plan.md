# Plano executável Codex — CNT v2.0
Decisões aprovadas 2026-12-14: incremental, logos offline, analytics Dart puro, gates strict, PRs small. Referências final-review.md, refinement-03.md, financial-analytics-catalog.md, charting-evaluation.md e implementation-readiness.md. 
## Protocolo de cada execução
Ler AGENTS.md e specs baseline/deltas; verificar git status e SHA; não sobrescrever trabalho local. Integrar branch de specs com main por PR revisado antes de código, sem merge automático. Criar branch por pacote a partir da base aprovada; se dependência não integrada, parar e informar. Escopo pequeno, fixtures fictícias, nenhum dado pessoal, segredo ou snapshot real. Não deploy/release/alterar DNS. Não alterar dependências sem justificativa/licença. Rodar format (arquivos alterados), flutter analyze, flutter test, Web build e Android DEV conforme ambiente/CI, testes específicos e regressão. Se gate não executável ou falhar, registrar comando/erro e bloquear aceite; não mascarar falhas. Atualizar tasks somente com evidência; PR pequeno para revisão, sem merge. 
## Pacotes (executar em ordem de dependências)
| ID | Dependências | Trabalho | Aceite específico |
|---|---|---|---|
| CNT-001 | nenhuma | checkout baseline, inventário completo, diff specs/main, reconciliar deltas e histórico, baseline CI/local | relatório SHA, comandos, falhas, OpenSpec validate, matriz de capacidades e testes |
| CNT-002 | 001 | POC FL Chart vs Graphic, fixtures 365/3650/50000 pontos e 4/8/12 gráficos | métricas P50/P95, memória, Web/Android, acessibilidade, máscara; ADR final aprovado antes adoção |
| CNT-003 | 001 | tokens, IBM Plex Sans licenciada, Lucide, marca, galeria DEV | golden claro/escuro, contraste, escala, galeria ausente release |
| CNT-004 | 003 | evoluir CntAssetLogo, manifesto local origem/licença, chave mercado/instrumento | renda fixa não Nubank genérico, cripto não BTC genérico, fallback offline, SVG/PNG, zero rede |
| CNT-005 | 003 | shell adaptativo 600/1024, rotas legadas, back, overlays | resize, teclado, toque, estado preservado |
| CNT-006 | 003 | Privacy Guard e preferências, exportações | máscara antes render, sem valores/geometria/semântica/metadados, confirmação real, backup íntegro |
| CNT-007 | 001,006 | motor Dart puro, adaptadores AppState/history, resultados tipados e metodologia | testes fixtures independentes, paridade, moeda/FX, cobertura, N/D; aprovar fórmulas antes uso |
| CNT-008 | 002,004,005,006,007 | Dashboard HFD-04, widgets/presets/layouts | edição transacional, persistência, reflow, KPIs coerentes |
| CNT-009 | 004,005,006,007 | Carteira HFP-03, colunas, detalhe, metas | filtros/CRUD preservados, preço médio/cotação corretos, DY/YoC consistentes |
| CNT-010 | 002,005,006,007 | Inteligência HFI-03, quatro abas, histórico | snapshots imutáveis, benchmark alinhado, sem série fabricada |
| CNT-011 | 002,004,006,007 | Proventos HFR-03, matrizes, eficiência, calendário, projeções | cinco tons, zero/N/D, legenda, detalhe, recebido/anunciado/estimado separados |
| CNT-012 | 004,005,006,007 | Lançamentos HFT-03, fluxos, cadastro e importação | duplicados/conflitos, cancelamento, compras/vendas não aportes |
| CNT-013 | 004,005,006,007 | Eventos HFE-03, Focus, watchlist, relevância | fonte oficial validada, cache, agenda/lista, links, notificações, sem carteira em requests Focus |
| CNT-014 | 003,005,006,007 | Configurações HFS-03 | preferências efetivas, migração, backup/restauração, layouts e acessibilidade |
| CNT-015 | 008–014 | catálogo P1/P2 por cobertura | fórmula versionada, fixtures, insuficiência N/D, sem estimativas como fatos |
| CNT-016 | todos | Design QA e regressão final | sete telas, três viewports, temas, offline, performance, builds DEV e evidências |
## Prompt inicial
Execute exclusivamente CNT-001. Leia openspec/AGENTS.md e a mudança ux-ui-platform-modernization, inclusive technical-audit.md. Fixe SHA da base atual, compare com baseline auditado, inventarie todas as fontes e testes, reconcilie requisitos sem remover histórico, execute baseline e validação OpenSpec com ferramentas disponíveis. Não implemente UI nem altere produção. Entregue relatório com comandos/resultados, matriz de regressão, divergências e blockers; proponha PR documental pequeno. Pare antes de CNT-002. 
## Saída padrão por pacote
SHA/base/branch, requisitos, arquivos alterados, testes e resultados reais, evidência visual quando aplicável, riscos, pendências, rollback e link PR. Não marcar concluído sem gates.