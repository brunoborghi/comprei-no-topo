# Portfolio overview — delta

Substitui o requisito **Responsive shell** de `openspec/specs/portfolio-overview/spec.md`. O emblema CNT sai do shell. O restante daquele spec permanece: carga do snapshot, rótulo de demo no hero, resumo de patrimônio, `?tab=` e persistência do tema.

## MODIFIED Requirements

### Requirement: Shell responsivo

Viewports com pelo menos 900 px de largura MUST usar a sidebar navy, a marca oficial **Pico + Ponto no Topo**, o título "Comprei no Topo" e o menu de seções. Viewports mais estreitos MUST usar a navegação inferior com Resumo, Carteira, Proventos, Lançamentos e Config, e MUST mostrar o hero no topo do Resumo. O build web MUST honrar `?tab=` de 0 a 4 na primeira carga.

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
