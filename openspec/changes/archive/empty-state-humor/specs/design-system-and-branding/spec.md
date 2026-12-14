# Design system e identidade visual

Delta sobre `openspec/specs/design-system-and-branding/spec.md`.

O restante do requisito de componentes (shell, KPI, pílula, logo, card, gráfico) permanece como na baseline. Abaixo ele está repetido só para o trecho do empty state ficar normativo junto com a tabela.

## MODIFIED Requirements

### Requirement: Componentes do design system

A implementação MUST oferecer estes widgets em `lib/design_system/`, lendo `CntTheme`:

| Widget | Papel |
| --- | --- |
| `CntAppShell` | Sidebar a partir de 900 px, navegação inferior abaixo disso, bloco de marca, resumo de patrimônio, troca de tema |
| `CntKpiCard` | Título, valor tabular, suporte, ícone, sparkline ou barra opcionais |
| `CntMetricPill` | Pílula neutra, positiva, negativa, de aviso, de variação e de rentabilidade |
| `CntAssetLogo` | Logo de ativo no quadrado branco, ou monograma |
| `CntSectionCard` | Card com cabeçalho de seção |
| `CntChartContainer` | Moldura, título e tooltip padrão de `fl_chart` |
| `CntEmptyState` | Ícone, título e uma linha opcional quando a lista ou o gráfico não tem dado |

O título de um estado vazio MUST nomear a ausência numa frase curta. A segunda linha MUST usar o humor leve da tabela, no espírito do nome Comprei no Topo, e MUST NOT zombar de prejuízo, de perda, de meta não atingida, de dado corrompido ou de valor em reais. Quando a tabela tiver botão, a instrução MUST estar no botão e MUST NOT repetir o manual na segunda linha. O botão MUST executar a ação da tabela.

Erro, diálogo de exclusão ou de restauração da demo, falha de importação, validação de formulário e cotação bloqueada MUST permanecer literais e MUST NOT usar o humor do estado vazio. A cotação bloqueada na Web MUST continuar com a frase "Navegador bloqueou o Yahoo Finance (CORS) — no app Android funciona". O feed bloqueado na Web, sem endereço de Worker, MUST continuar com a frase "Navegador bloqueou a CVM e o RSS (CORS) — no app Android funciona. A agenda local continua." Essa frase de feed é o status depois que o botão falha, não o texto do vazio. O diálogo de restaurar a demo MUST continuar avisando que lançamentos manuais e importações serão perdidos.

Os textos MUST ser os desta tabela. `{Classe}` MUST ser o rótulo já usado por `classMeta`.

| Id | Título | Segunda linha | Botão |
| --- | --- | --- | --- |
| `carteira-busca` | Nenhum ativo encontrado. | Nem no topo. Tente outro ticker ou outro nome. | — |
| `carteira-vazia` | Nenhum ativo na carteira. | O topo está livre. Quando entrar uma posição, ela aparece aqui. | — |
| `lancamentos-filtro` | Nenhum lançamento com esse filtro. | O topo também passa um pregão sem ordem. | — |
| `lancamentos-vazio` | Nenhum lançamento. | A primeira ordem ainda não foi lançada. O botão de novo lançamento continua aí. | — |
| `folha-lancamentos` | Nenhum lançamento neste ativo. | Entrou na carteira sem deixar rastro. O próximo fica registrado aqui. | — |
| `proventos-filtro` | Nenhum provento com esse filtro. | O caixa ainda não avisou. Vale outro status ou outro ticker. | — |
| `proventos-vazio` | Nenhum provento por aqui. | Quando houver pagamento, a linha aparece. Até lá, o gráfico espera. | — |
| `aporte` | Nenhum ativo abaixo do % ideal. | Até quem compra no topo acerta o peso às vezes. | — |
| `resumo-eventos` | Nenhum evento futuro na carteira. | A agenda está mais quieta que o grupo. Ver agenda continua aí. | — |
| `agenda-filtro` | Nenhum evento com esse filtro. | O recorte ficou exigente. As datas dos proventos locais continuam na agenda quando o filtro deixa. | — |
| `docs-demo` | Nenhum documento de demonstração com esse filtro. | Até a demo tem limite. Os exemplos usam só os tickers fictícios desta carteira. | — |
| `docs-cache` | Nenhum documento CVM em cache. | A CVM ainda não passou por aqui. O topo espera sentado. | Atualizar documentos |
| `noticias-filtro` | Nenhuma manchete com esse filtro. | O mercado falou de outra coisa. A busca não completa com notícia genérica. | — |
| `noticias-demo` | Nenhuma notícia de demonstração com esse filtro. | Os exemplos são fictícios e só citam ticker da carteira demo. | — |
| `noticias-vazia` | Nenhuma notícia da carteira ativa. | Silêncio no feed. Até o topo ficou sem assunto. | Buscar notícias |
| `classe-sem-protocolo` | {Classe} não protocola documento CVM nesta agenda. | O topo não insiste. Essa classe fica de fora da CVM. | Ver outras classes |
| `serie-grafico` | Nenhuma série no gráfico. | O topo ficou sem régua. | Mostrar todas as séries |

Durante a migração, o `Pal` atual MAY delegar para `CntTheme`. Tela migrada MUST usar os widgets novos. Ao fim da migração, tela MUST NOT instanciar o emblema CNT.

#### Scenario: Estado vazio de lançamento no ativo

- **GIVEN** um ativo sem lançamentos
- **WHEN** a lista de lançamentos desse ativo é desenhada
- **THEN** o título é "Nenhum lançamento neste ativo."
- **THEN** a segunda linha é "Entrou na carteira sem deixar rastro. O próximo fica registrado aqui."
- **THEN** o texto não zomba de prejuízo nem de meta

#### Scenario: Busca da Carteira

- **GIVEN** posições abertas e uma busca que não encontra ticker nem nome
- **WHEN** a Carteira é desenhada
- **THEN** o texto visível contém "Nenhum ativo encontrado." e "Nem no topo. Tente outro ticker ou outro nome."

#### Scenario: Importação inválida

- **GIVEN** um JSON sem a lista `positions`
- **WHEN** o usuário importa
- **THEN** a carteira atual permanece e a frase diz que o arquivo não parece um snapshot do Comprei no Topo
- **THEN** a frase não faz piada

#### Scenario: Cotação bloqueada

- **GIVEN** a build Web e um navegador que bloqueia o Yahoo Finance
- **WHEN** o usuário atualiza as cotações
- **THEN** o status contém "Navegador bloqueou o Yahoo Finance (CORS) — no app Android funciona"

#### Scenario: Série desligada

- **GIVEN** o gráfico de rentabilidade com todas as séries desligadas
- **WHEN** o gráfico é desenhado
- **THEN** o título é "Nenhuma série no gráfico." e a segunda linha é "O topo ficou sem régua."
- **THEN** o botão "Mostrar todas as séries" volta a desenhar as séries

#### Scenario: Documento sem cache

- **GIVEN** uma carteira que não é demo e nenhum documento CVM em cache
- **WHEN** o segmento Documentos é desenhado
- **THEN** a segunda linha é "A CVM ainda não passou por aqui. O topo espera sentado."
- **THEN** o botão "Atualizar documentos" dispara a atualização
- **THEN** se a atualização falhar por CORS, o status usa a frase literal do feed, e o vazio não a repete

#### Scenario: Logo de ativo preservado

- **GIVEN** uma posição em PETR4 sem rede
- **WHEN** a linha é pintada
- **THEN** `CntAssetLogo` mostra `assets/logos/PETR4.svg` num quadrado branco de cantos arredondados
- **THEN** a marca do ativo não é recolorida

#### Scenario: Ticker sem logo

- **GIVEN** um ticker fora de `assets/logos/`
- **WHEN** a linha é pintada
- **THEN** o fallback é um monograma local
- **THEN** o app não pede logo na rede
