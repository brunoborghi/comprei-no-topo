# Modernização UX/UI
## Why
Evoluir integralmente a experiência Web e Android para Hybrid Investment Intelligence, preservando privacidade e capacidades existentes.
## Decisões aprovadas — 2026-12-14
Nome Comprei no Topo; rebranding completo com novo logotipo; violeta e índigo; IBM Plex Sans; tema padrão sistema com claro/escuro; densidade configurável; navegação adaptativa; dashboard com widgets personalizáveis; ocultação global de valores financeiros; avaliação comparativa de gráficos antes da escolha.
## Escopo
Identidade, tokens, componentes, navegação, Resumo, Carteira, Proventos, Lançamentos, Eventos/Documentos/Notícias, Config e inteligência patrimonial existente. Auditoria estática inicial em audit.md; auditoria visual ainda pendente.
## Non-goals
Sem backend, login, analytics, sincronização, transmissão de snapshots, alteração de cálculos financeiros, IDs de aplicação, signing, infraestrutura ou deploy. Preservar contratos locais e links existentes. Nenhum dado real em testes ou evidências.
## Gates
Validar tecnicamente os ativos de marca e validar breakpoints aprovados e aprovar ADR final de gráficos antes das respectivas implementações. Não confundir aprovação da direção com aprovação desses detalhes. Submeter proposta ao mantenedor antes de editar código. Atualizar diretrizes conflitantes de openspec/project.md e specs baseline quando aprovado e arquivado.
## Aprovação de identidade — 2026-12-14
Conceito C Topo em Destaque e painel v2.0 aprovados pelo mantenedor. Fontes vetoriais em assets/brand/v2; integração e validação técnica pendentes. Validação técnica dos breakpoints e ADR final de gráficos permanecem.

## Aprovação do dashboard — 2026-12-14
Mantenedor aprovou protótipo interativo e catálogo de 11 widgets; layout responsivo compartilhado, drag and drop com controles acessíveis, três presets nativos e múltiplos layouts personalizados, última preferência de máscara persistida, confirmação explícita para exportar valores reais com máscara ativa, salvar/cancelar edição. Fonte: aprovação explícita nesta conversa. Protótipo usa dados fictícios e não constitui implementação Flutter. Ver design.md e specs/portfolio-overview/spec.md.

## Aprovação Charting Engine — 2026-12-14
Direção aprovada: FL Chart inicial condicionado à POC FL Chart/Graphic; catálogo progressivo P0/P1/P2; interação avançada. Ver charting-evaluation.md e adr-charting-engine.md. ADR final e evidências de POC pendentes.

## Aprovação Adaptive Experience — 2026-12-14
Mantenedor aprovou breakpoints 600/1024 dp, mobile Início/Carteira/Análises/Proventos/Mais, rail intermediário, sidebar recolhível expandida, Eventos e Notícias unificados, gestão completa de layouts, máscara inicial ativa, exportação visual mascarada ou real confirmada, Lucide e homologação obrigatória de alta fidelidade antes da implementação das respectivas telas. Protótipos anteriores são referências funcionais, não especificações pixel-perfect. Fonte: aprovação explícita nesta conversa. Nenhuma aprovação de design final ou autorização de implementação decorre desta decisão.

## Reconciliação técnica CNT-001

A exclusão de analytics refere-se à telemetria. O catálogo financeiro aprovado trata de análise exclusivamente local em Dart puro. Os cálculos e o schema atuais continuam como base de paridade. Novas metodologias e campos dependem de revisão, versionamento, cobertura, testes e deltas próprios antes da implementação. A prioridade é preservar o histórico imutável e distinguir referência, observação e estimativa.

Os blocos MODIFIED desta mudança propõem a transição da identidade, tema, navegação, ordem dos widgets e logos. Os títulos legados são mantidos para correspondência com a base. A revisão deve considerar os deltas de portfolio-intelligence-history para Wealth summary e Bundled monthly benchmarks. Nenhum arquivamento ou mudança de dados é parte do CNT-001.
