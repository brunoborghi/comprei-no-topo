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

O título de um estado vazio MUST nomear a ausência numa frase curta. A segunda linha MAY usar humor leve e autodepreciativo, no espírito do nome Comprei no Topo, quando a tabela deste requisito marcar humor. Essa segunda linha MUST NOT zombar de prejuízo, de perda, de meta não atingida, de dado corrompido ou de valor em reais. Quando a tabela marcar a segunda linha como literal, ela MUST ser a frase da tabela, sem piada.

Erro, diálogo de exclusão ou de restauração da demo, falha de importação, validação de formulário e cotação bloqueada MUST permanecer literais e MUST NOT usar o humor do estado vazio. A cotação bloqueada na Web MUST continuar com a frase "Navegador bloqueou o Yahoo Finance (CORS) — no app Android funciona". O feed bloqueado na Web, sem endereço de Worker, MUST continuar com a frase "Navegador bloqueou a CVM e o RSS (CORS) — no app Android funciona. A agenda local continua." O diálogo de restaurar a demo MUST continuar avisando que lançamentos manuais e importações serão perdidos. O gráfico de rentabilidade com todas as séries desligadas MUST continuar com a frase "Selecione ao menos uma série".

Os textos MUST ser os desta tabela. `{Classe}` MUST ser o rótulo já usado por `classMeta`.

| Id | Título | Segunda linha | Tom da segunda linha |
| --- | --- | --- | --- |
| `carteira-busca` | Nenhum ativo encontrado. | Nem no topo. Tente outro ticker ou outro nome. | humor |
| `carteira-vazia` | Nenhum ativo na carteira. | O topo está livre. Quando entrar uma posição, ela aparece aqui. | humor |
| `lancamentos-filtro` | Nenhum lançamento com esse filtro. | O topo também passa um pregão sem ordem. | humor |
| `lancamentos-vazio` | Nenhum lançamento. | A primeira ordem ainda não foi lançada. O botão de novo lançamento continua aí. | humor |
| `folha-lancamentos` | Nenhum lançamento neste ativo. | Entrou na carteira sem deixar rastro. O próximo fica registrado aqui. | humor |
| `proventos-filtro` | Nenhum provento com esse filtro. | O caixa ainda não avisou. Vale outro status ou outro ticker. | humor |
| `proventos-vazio` | Nenhum provento por aqui. | Quando houver pagamento, a linha aparece. Até lá, o gráfico espera. | humor |
| `aporte` | Nenhum ativo abaixo do % ideal. | Até quem compra no topo acerta o peso às vezes. | humor |
| `resumo-eventos` | Nenhum evento futuro na carteira. | A agenda está mais quieta que o grupo. Ver agenda continua aí. | humor |
| `agenda-filtro` | Nenhum evento com esse filtro. | O recorte ficou exigente. As datas dos proventos locais continuam na agenda quando o filtro deixa. | humor |
| `docs-demo` | Nenhum documento de demonstração com esse filtro. | Até a demo tem limite. Os exemplos usam só os tickers fictícios desta carteira. | humor |
| `docs-cache` | Nenhum documento CVM em cache. | No Android, atualize para buscar os documentos. Na Web, sem o endereço do Worker, o navegador não alcança a CVM. | literal |
| `noticias-filtro` | Nenhuma manchete com esse filtro. | O mercado falou de outra coisa. A busca não completa com notícia genérica. | humor |
| `noticias-demo` | Nenhuma notícia de demonstração com esse filtro. | Os exemplos são fictícios e só citam ticker da carteira demo. | humor |
| `noticias-vazia` | Nenhuma notícia da carteira ativa. | Atualize para buscar as manchetes dos tickers ativos. Na Web, sem o endereço do Worker, o navegador não alcança o feed. | literal |
| `classe-sem-protocolo` | {Classe} não protocola documento CVM nesta agenda. | Não é falha de rede. Datas de provento, quando existem, aparecem nas outras classes. | literal |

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
- **THEN** a frase é "Selecione ao menos uma série"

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
