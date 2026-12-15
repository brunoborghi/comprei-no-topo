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

## MODIFIED Requirements

### Requirement: Shell desktop e celular

O destino Eventos MUST aparecer no menu Mais abaixo de 600 dp, no rail entre 600 e 1023 dp e na sidebar recolhível a partir de 1024 dp. O app MUST preservar ?view=eventos, o significado de ?tab=0..4, o atalho Ver agenda e o retorno ao destino anterior.

#### Scenario: Rotas antigas

- **GIVEN** uma URL de aba ou agenda
- **WHEN** o shell interpreta o destino
- **THEN** Em viewport abaixo de 600 dp, a barra inferior SHALL ter exatamente os cinco destinos Início, Carteira, Análises, Proventos e Mais. Eventos no celular SHALL abrir como rota com voltar, por cima do shell, a partir do card do Resumo, e o índice selecionado da barra SHALL permanecer entre 0 e 4. A Web SHALL continuar honrando `?tab=` de 0 a 4 com o mesmo destino de hoje. `?view=eventos` SHALL abrir Eventos na primeira carga sem mudar o significado de `?tab=`.

#### Scenario: Celular

- **GIVEN** um viewport abaixo de 600 dp
- **WHEN** o usuário abre o app
- **THEN** a barra mostra cinco destinos e não mostra Eventos como sexto item

#### Scenario: Atalho do Resumo no celular

- **GIVEN** um viewport abaixo de 600 dp na aba Resumo
- **WHEN** o usuário abre Ver agenda
- **THEN** Eventos cobre a tela e voltar retorna ao Resumo com a barra ainda nos cinco destinos

#### Scenario: Desktop

- **GIVEN** um viewport de pelo menos 1024 dp
- **WHEN** o usuário escolhe Eventos no sidebar
- **THEN** a área principal mostra Agenda, Documentos e Notícias, e o item Eventos fica ativo no sidebar

#### Scenario: Link antigo de aba

- **GIVEN** a build Web aberta com `?tab=2`
- **WHEN** a primeira carga termina
- **THEN** Proventos está visível, como antes deste change

#### Scenario: Link direto da agenda

- **GIVEN** a build Web aberta com `?view=eventos` e sem `?tab=`
- **WHEN** a primeira carga termina
- **THEN** Eventos está visível e `?tab=0` continua significando Resumo quando usado sozinho
