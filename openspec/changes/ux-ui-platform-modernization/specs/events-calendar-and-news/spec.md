## ADDED Requirements
### Requirement: Filtros progressivos
O app MUST manter busca visível e agrupar filtros em painel acessível por botão Filtros, com contagem de filtros ativos, limpar e poucos atalhos rápidos; MUST preservar filtros, segmentos e regras existentes.
#### Scenario: Limpar filtros
- GIVEN filtros ativos
- WHEN o usuário limpa os filtros
- THEN a lista volta ao recorte padrão e a contagem é atualizada.
