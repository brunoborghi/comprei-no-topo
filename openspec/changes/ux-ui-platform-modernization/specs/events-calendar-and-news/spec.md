## ADDED Requirements
### Requirement: Filtros progressivos
O app MUST manter busca visível e agrupar filtros em painel acessível por botão Filtros, com contagem de filtros ativos, limpar e poucos atalhos rápidos; MUST preservar filtros, segmentos e regras existentes.
#### Scenario: Limpar filtros
- GIVEN filtros ativos
- WHEN o usuário limpa os filtros
- THEN a lista volta ao recorte padrão e a contagem é atualizada.

### Requirement: Destino unificado
O app MUST manter Eventos e Notícias em um destino unificado com segmentos Agenda, Documentos e Notícias, preservando capacidades e filtros existentes.
#### Scenario: Acesso por Mais
- GIVEN viewport compacto
- WHEN usuário abre Mais e seleciona Eventos
- THEN os três segmentos estão acessíveis no destino unificado.

### Requirement: Inteligência contextual local
O app MUST associar eventos por ativo, setor e exposição local com justificativa; MUST manter watchlist e favoritos localmente; MUST NOT transmitir carteira para contextualização nem apresentar relevância como causalidade.
#### Scenario: Evento relacionado
- GIVEN evento público e posição local
- WHEN usuário consulta contexto
- THEN vínculo é explicado localmente e máscara protege dados patrimoniais.
### Requirement: Agenda macroeconômica e Focus
O app MUST incluir agenda corporativa e macroeconômica e acesso ao Focus oficial, distinguindo expectativas de mercado de dados realizados e projeções do BCB; MUST informar fonte, horizonte e data, e indicar cache desatualizado.
#### Scenario: Fonte indisponível
- GIVEN falha de atualização Focus
- WHEN usuário abre painel
- THEN último dado válido é identificado com data e estado desatualizado ou indisponível, sem fabricar projeção.
