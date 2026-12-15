# Portfolio overview

## Purpose

The Resumo screen is the home of the portfolio: total wealth, progress toward the goal, a short reading of performance, and the cards that explain where the money is.

## Requirements

### Requirement: Local snapshot boots the app

The app MUST load the last saved snapshot from device or browser storage when that JSON parses. When nothing is saved, or the saved JSON is invalid, it MUST load `assets/initial_snapshot.json`, persist that result, and continue. An invalid local blob MUST surface a short error and MUST NOT block the demo from opening.

#### Scenario: First launch

- **GIVEN** no local snapshot
- **WHEN** the app finishes loading
- **THEN** Resumo shows the bundled portfolio, including its name, patrimônio, and goals

#### Scenario: Corrupt local data

- **GIVEN** stored JSON that is not a snapshot
- **WHEN** the app starts
- **THEN** the bundled snapshot is shown and the user is told the local data was replaced

### Requirement: Demo data is labeled as demo

While `source.kind` is `demo`, the mobile hero MUST say the portfolio is fictional demo data. After a successful import of a snapshot whose source is not `demo`, the hero MUST describe the portfolio as local to the device instead of as a third-party terminal.

#### Scenario: Bundled demo

- **GIVEN** the bundled snapshot
- **WHEN** Resumo is visible
- **THEN** the hero subtitle states that the figures are demo data

### Requirement: Wealth summary

Resumo MUST show patrimônio in BRL, progress against `portfolio.targetPatrimony`, price variation, and the reference return since March 2020 when `assets/benchmarks_monthly.json` loads. It MUST show the top five positions by market value, sleeve allocation, invested-capital versus current wealth, the two goals (patrimônio and average monthly dividends), and an aporte suggestion for the configured monthly contribution.

#### Scenario: Goal progress

- **GIVEN** a snapshot with a positive target patrimônio
- **WHEN** Resumo is visible
- **THEN** the progress bar is current wealth divided by that target, clamped for display, and the remaining amount is shown in BRL

### Requirement: Shell responsivo

Viewports com pelo menos 900 px de largura MUST usar a sidebar navy, a marca oficial **Pico + Ponto no Topo**, o título "Comprei no Topo" e o menu de seções.

#### Scenario: Identidade e dados da barra lateral

- **GIVEN** uma carteira demo ou local
- **WHEN** o shell apresenta a marca e o patrimônio
- **THEN** Viewports mais estreitos MUST usar a navegação inferior com Resumo, Carteira, Proventos, Lançamentos e Config, e MUST mostrar o hero no topo do Resumo. O build web MUST honrar `?tab=` de 0 a 4 na primeira carga.

A marca do shell MUST ser o pico com o ponto no topo. O shell MUST NOT desenhar as letras CNT. O subtítulo da marca na sidebar MUST distinguir carteira demo de carteira local, com a mesma regra do hero. O resumo de patrimônio da sidebar MUST mostrar a meta configurada em `portfolio.targetPatrimony`.

#### Scenario: Layout estreito

- **GIVEN** um viewport abaixo de 900 px
- **WHEN** a pessoa abre o app
- **THEN** a navegação inferior está visível e a sidebar não está

#### Scenario: Marca no shell largo

- **GIVEN** um viewport de pelo menos 900 px
- **WHEN** o shell é desenhado
- **THEN** a sidebar mostra o pico com o ponto no topo e o nome "Comprei no Topo", e as letras CNT não aparecem na sidebar, na splash nem no hero

#### Scenario: Subtítulo na demo

- **GIVEN** `source.kind` igual a `demo`
- **WHEN** a sidebar está visível
- **THEN** o subtítulo da marca informa que os dados são demo

#### Scenario: Subtítulo na carteira local

- **GIVEN** um snapshot cuja origem não é `demo`
- **WHEN** a sidebar está visível
- **THEN** o subtítulo descreve a carteira como local ao aparelho

#### Scenario: Meta da sidebar

- **GIVEN** um `targetPatrimony` diferente de R$ 1.000.000
- **WHEN** o resumo de patrimônio da sidebar está visível
- **THEN** o texto da meta usa esse valor configurado

### Requirement: Theme

The user MUST be able to switch between the dark navy theme and the light theme from the sidebar and from Config. The choice MUST persist in the local snapshot settings.

#### Scenario: Persist theme

- **GIVEN** the user selects the light theme
- **WHEN** the app is opened again on the same browser or device
- **THEN** the light theme is still selected

### Requirement: Card de próximos eventos no Resumo

O Resumo SHALL mostrar um card "Próximos eventos" imediatamente depois da grade de KPIs, na largura do conteúdo, no celular e no desktop.

#### Scenario: Conteúdo e acesso à agenda

- **GIVEN** qualquer quantidade de próximos eventos
- **WHEN** o Resumo apresenta o card
- **THEN** O card SHALL listar no máximo três eventos `isUpcoming` das posições ativas, o mais próximo primeiro. Cada linha SHALL mostrar a data, o ticker e o título. O card SHALL oferecer um controle "Ver agenda" que abre a tela Eventos definida na capacidade `events-calendar-and-news`. Enquanto `source.kind` é `demo` e os eventos exibidos vêm do exemplo embarcado, o card SHALL dizer que é demonstração. Se não houver evento futuro, o card SHALL usar o texto `resumo-eventos` da capacidade `design-system-and-branding`: título "Nenhum evento futuro na carteira." e segunda linha "A agenda está mais quieta que o grupo. Ver agenda continua aí." O controle "Ver agenda" SHALL permanecer. Falha de atualização SHALL NOT apagar o card se ainda existirem eventos para mostrar.

#### Scenario: Três próximos na demo

- **GIVEN** a demo com pelo menos três eventos futuros na agenda
- **WHEN** o Resumo está visível
- **THEN** o card mostra três linhas, da data mais próxima para a mais distante, e identifica os dados como demonstração

#### Scenario: Nenhum evento futuro

- **GIVEN** uma carteira cujos eventos estão todos no passado
- **WHEN** o Resumo está visível
- **THEN** o card mostra "Nenhum evento futuro na carteira." e "A agenda está mais quieta que o grupo. Ver agenda continua aí."
- **THEN** o controle "Ver agenda" ainda abre Eventos

#### Scenario: Posição inativa

- **GIVEN** um evento futuro de um ticker que não é posição ativa
- **WHEN** o card é montado
- **THEN** esse evento não ocupa uma das três vagas

#### Scenario: Lugar do card

- **GIVEN** o Resumo com a grade de KPIs e o card de rentabilidade
- **WHEN** a página é desenhada em viewport estreita ou larga
- **THEN** o card de próximos eventos fica depois da grade de KPIs e antes do card de rentabilidade
