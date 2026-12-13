# Portfolio overview

Delta sobre `openspec/specs/portfolio-overview/spec.md`. O requisito "Responsive shell" da baseline permanece: cinco destinos na barra estreita e `?tab=` de 0 a 4. A regra nova de Eventos está na capacidade `events-calendar-and-news`. Aqui entra só o card do Resumo.

## ADDED Requirements

### Requirement: Card de próximos eventos no Resumo

O Resumo SHALL mostrar um card "Próximos eventos" imediatamente depois da grade de KPIs, na largura do conteúdo, no celular e no desktop. O card SHALL listar no máximo três eventos `isUpcoming` das posições ativas, o mais próximo primeiro. Cada linha SHALL mostrar a data, o ticker e o título. O card SHALL oferecer um controle "Ver agenda" que abre a tela Eventos definida na capacidade `events-calendar-and-news`. Enquanto `source.kind` é `demo` e os eventos exibidos vêm do exemplo embarcado, o card SHALL dizer que é demonstração. Se não houver evento futuro, o card SHALL dizer que não há evento futuro na carteira e SHALL manter o controle "Ver agenda". Falha de atualização SHALL NOT apagar o card se ainda existirem eventos para mostrar.

#### Scenario: Três próximos na demo

- **GIVEN** a demo com pelo menos três eventos futuros na agenda
- **WHEN** o Resumo está visível
- **THEN** o card mostra três linhas, da data mais próxima para a mais distante, e identifica os dados como demonstração

#### Scenario: Nenhum evento futuro

- **GIVEN** uma carteira cujos eventos estão todos no passado
- **WHEN** o Resumo está visível
- **THEN** o card informa que não há evento futuro e o controle "Ver agenda" ainda abre Eventos

#### Scenario: Posição inativa

- **GIVEN** um evento futuro de um ticker que não é posição ativa
- **WHEN** o card é montado
- **THEN** esse evento não ocupa uma das três vagas

#### Scenario: Lugar do card

- **GIVEN** o Resumo com a grade de KPIs e o card de rentabilidade
- **WHEN** a página é desenhada em viewport estreita ou larga
- **THEN** o card de próximos eventos fica depois da grade de KPIs e antes do card de rentabilidade
