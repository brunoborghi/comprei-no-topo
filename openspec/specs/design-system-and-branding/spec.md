# Design system e identidade visual

## Purpose

Cobre a marca **Pico + Ponto no Topo**, os tokens Dark e Light, a densidade das telas e os componentes que a implementação coloca em `lib/design_system/`.

Os números abaixo são normativos. `design.md` explica a medida no JPEG de referência e o contraste de cada par.

## Requirements

### Requirement: Marca oficial Pico + Ponto no Topo

O app MUST desenhar a marca como SVG vetorial: um traço branco de gráfico que sobe num degrau à esquerda, desce num vale curto, sobe ao pico e desce numa rampa longa até a base direita, com bases horizontais nas duas pontas.

#### Scenario: Geometria por tamanho

- **GIVEN** uma superfície com marca
- **WHEN** a marca é dimensionada e posicionada
- **THEN** O miolo MUST levar gradiente de esmeralda para navy. Um círculo `#00E599` com brilho MUST sentar no vértice. O campo da marca, quando houver fundo próprio, MUST ser `#080E1C`.

A geometria completa MUST ser a usada a partir de 48 px de altura do traço. Abaixo disso, favicon de 16 px e de 32 px MUST usar a marca simplificada: pico, ponto, duas rampas e duas bases, sem o degrau da esquerda.

O JPEG em `openspec/changes/archive/add-brand-identity-and-design-system/assets/logo-reference.jpg` é a referência visual. O app MUST NOT empacotar esse JPEG. O app MUST NOT exibir as letras CNT.

A área de respiro em volta da marca MUST ser, no mínimo, o diâmetro do ponto. A marca MUST NOT ser esticada, rotacionada ou recolorida fora das variantes deste requisito.

#### Scenario: Shell e splash

- **GIVEN** o app aberto
- **WHEN** a splash, a sidebar ou o hero do Resumo é desenhado
- **THEN** a marca visível é o pico com o ponto `#00E599` no topo
- **THEN** o texto CNT não é desenhado

#### Scenario: Favicon pequeno

- **GIVEN** o favicon de 16 px ou 32 px
- **WHEN** o ícone é gerado a partir do SVG
- **THEN** o ponto e o pico continuam legíveis
- **THEN** o degrau da esquerda não entra nessa versão

#### Scenario: Área de respiro

- **GIVEN** a marca ao lado de um texto ou da borda de um ícone
- **WHEN** o layout é medido
- **THEN** a distância até o conteúdo vizinho é pelo menos o diâmetro do ponto

### Requirement: Variantes da marca

A marca MUST ter variantes canônica, sobre claro e monocromáticas derivadas do mesmo desenho.

#### Scenario: Aplicação das variantes

- **GIVEN** as variantes vetoriais
- **WHEN** a marca aparece no app ou em material externo
- **THEN** A implementação MUST produzir estas variantes, todas a partir do mesmo desenho:

| Variante | Traço | Ponto | Campo |
| --- | --- | --- | --- |
| Canônica | `#FFFFFF` | `#00E599` com brilho | `#080E1C` |
| Sobre claro | `#080E1C` | `#00E599` | transparente |
| Monocromática clara | `#FFFFFF` | `#FFFFFF` | `#080E1C` |
| Monocromática escura | `#080E1C` | `#080E1C` | `#FFFFFF` |

Dentro do app, sidebar, splash, hero e ícone de plataforma MUST usar a variante canônica. A variante sobre claro existe para superfície branca fora desses campos. A monocromática MUST ser a camada que o Android 13 tinta no ícone temático.

#### Scenario: Campo navy no app

- **GIVEN** a sidebar ou a splash, no tema claro ou no escuro
- **WHEN** a marca é pintada
- **THEN** o campo atrás dela é `#080E1C` e o traço é branco

#### Scenario: Ícone temático

- **GIVEN** o ícone adaptativo Android
- **WHEN** o sistema pede a camada monocromática
- **THEN** a silhueta do pico e do ponto é um único alfa, sem o gradiente colorido

### Requirement: Assinatura com o nome

O conjunto marca + nome MUST usar o texto **Comprei no Topo** em Plus Jakarta Sans, peso 800. O app MUST NOT abreviar esse nome para CNT. Na sidebar o conjunto é horizontal: marca larga, depois o nome numa linha. Na splash o conjunto é vertical: marca, depois o nome. O nome MUST NOT quebrar no meio de uma palavra.

O `short_name` do manifest web MUST ser `Comprei`. O título visível da janela, o rótulo Android e o apple-touch-icon MUST usar **Comprei no Topo**.

#### Scenario: Nome por extenso

- **GIVEN** a sidebar com largura de 240 px
- **WHEN** o bloco de marca é desenhado
- **THEN** o texto lê "Comprei no Topo" numa linha, ao lado da marca larga
- **THEN** as letras CNT não aparecem

### Requirement: Assets de plataforma

O app MUST versionar os recursos de plataforma gerados a partir do SVG mestre.

#### Scenario: Exportação para launchers e navegadores

- **GIVEN** o SVG mestre
- **WHEN** os recursos Android e Web são gerados
- **THEN** A implementação MUST gerar, a partir do SVG, e versionar:

- Android: ícone adaptativo com background `#080E1C`, foreground do pico dentro da zona segura de 66 dp num canvas de 108 dp, e camada monocromática. Mipmaps legados mdpi 48, hdpi 72, xhdpi 96, xxhdpi 144, xxxhdpi 192.
- Android splash: `windowBackground` `#080E1C` no tema claro e no noturno do sistema, com a marca centrada. A splash Flutter usa a mesma marca e o mesmo campo.
- Web: favicon 32 px e 16 px (marca simplificada), `Icon-192.png`, `Icon-512.png`, `Icon-maskable-192.png`, `Icon-maskable-512.png`. No maskable, o pico, o ponto e as bases MUST caber no círculo central de 80% do lado. O campo navy MUST preencher o canvas inteiro.
- `manifest.json`: `background_color` e `theme_color` MUST ser `#080E1C`.

As bases horizontais da marca MUST permanecer visíveis no círculo do ícone adaptativo e no maskable. O corte do sistema MUST recortar navy, não o traço.

#### Scenario: Ícone adaptativo

- **GIVEN** o launcher Android com máscara circular
- **WHEN** o ícone é aplicado
- **THEN** o fundo visível é `#080E1C`
- **THEN** o pico, o ponto e as duas bases aparecem inteiros dentro da zona segura

#### Scenario: PWA maskable

- **GIVEN** o ícone maskable de 512 px
- **WHEN** a plataforma aplica a máscara circular
- **THEN** o ponto e as bases continuam dentro do círculo central de 80%

#### Scenario: Splash escura

- **GIVEN** a abertura do app Android, com o sistema em tema claro ou escuro
- **WHEN** a janela nativa aparece antes do primeiro frame Flutter
- **THEN** o fundo é `#080E1C`, não branco

### Requirement: Tokens semânticos nos dois temas

O tema MUST expor um `ThemeExtension` (`CntTheme`) com os tokens abaixo.

#### Scenario: Paleta por superfície

- **GIVEN** os temas claro e escuro
- **WHEN** o app resolve tokens para cada superfície e estado
- **THEN** Widget de tela MUST ler cor de superfície, texto, borda e acento por esse extension. Widget de tela MUST NOT repetir o hex de superfície, texto, borda ou tooltip.

| Token | Escuro | Claro |
| --- | --- | --- |
| `surfaceCanvas` | `#060B16` | `#F4F7FB` |
| `surfaceCard` | `#0D1526` | `#FFFFFF` |
| `surfaceElevated` | `#131E35` | `#F8FAFC` |
| `sidebarBg` | `#080E1C` | `#080E1C` |
| `brandEmerald` | `#10B981` | `#10B981` |
| `brandEmeraldBright` | `#00E599` | `#00E599` |
| `brandCobalt` | `#2563EB` | `#2563EB` |
| `positive` | `#10B981` | `#047857` |
| `negative` | `#F43F5E` | `#BE123C` |
| `warning` | `#F59E0B` | `#B45309` |
| `textPrimary` | `#E2E8F0` | `#0B1220` |
| `textSecondary` | `#94A3B8` | `#334155` |
| `borderSubtle` | `#1C2840` | `#E2E8F0` |
| `textOnEmerald` | `#06281C` | `#06281C` |
| `sidebarText` | `#FFFFFF` | `#FFFFFF` |
| `sidebarMuted` | `#94A3B8` | `#94A3B8` |

`brandEmeraldBright` MUST ser usado só no ponto da marca e no brilho desse ponto. Texto de ganho MUST usar `positive`. Preenchimento esmeralda com rótulo MUST usar fundo `brandEmerald` e rótulo `textOnEmerald`.

Texto pequeno em cobalto MUST usar `#60A5FA` no escuro e `#1D4ED8` no claro. `brandCobalt` `#2563EB` colore ícone, traço e preenchimento.

O hero do Resumo e a sidebar MUST permanecer em campo de marca nos dois temas. O gradiente do hero MUST ser `#0A1630` → `#0F2A5F` → `#0B3B4A`. A sidebar MAY degradar de `sidebarBg` até `#0A1428`.

As cores de classe continuam as de `classMeta` no tema escuro. No tema claro, ícone e barra da classe MUST usar o degrau escuro: FIIs `#1D4ED8`, Ações BR `#047857`, Renda Fixa `#B45309`, Previdência `#6D28D9`, Stocks EUA `#0E7490`, Tesouro `#C2410C`, BDRs `#BE123C`, Cripto `#A16207`. O nome da classe MUST usar `textPrimary`.

O tema escuro MUST continuar o padrão quando não houver preferência salva. A troca e a persistência seguem o requisito de tema já especificado em `portfolio-overview`.

#### Scenario: Card no tema claro

- **GIVEN** o tema claro
- **WHEN** um card de Resumo ou Carteira é desenhado
- **THEN** o fundo do card é `#FFFFFF` e o texto principal é `#0B1220`
- **THEN** a sidebar atrás da marca continua `#080E1C`

#### Scenario: Ganho legível no claro

- **GIVEN** o tema claro e uma variação positiva
- **WHEN** o percentual é pintado como texto
- **THEN** a cor é `#047857`

#### Scenario: Ponto fora do texto

- **GIVEN** qualquer tema
- **WHEN** um valor monetário ou um rótulo é pintado
- **THEN** a cor do texto não é `#00E599`

### Requirement: Contraste WCAG AA

Texto corrido, rótulo e número MUST atingir contraste de pelo menos 4,5:1 contra a superfície imediatamente atrás.

#### Scenario: Validação de novas cores

- **GIVEN** um par de cores novo
- **WHEN** o contraste é medido para inclusão no tema
- **THEN** Texto grande (18 px regular ou 14 px negrito, ou maior) MUST atingir 3:1. Ícone que comunica estado e traço de gráfico MUST atingir 3:1 contra a superfície adjacente. Componente inativo MAY ficar abaixo disso.

Os pares normativos deste spec foram medidos contra `surfaceCanvas`, `surfaceCard` ou o preenchimento do controle e passam esses limites. Um token novo MUST repetir essa medição antes de entrar no tema.

#### Scenario: Texto secundário no canvas claro

- **GIVEN** o tema claro
- **WHEN** um subtítulo usa `textSecondary` sobre `surfaceCanvas`
- **THEN** o par é `#334155` sobre `#F4F7FB`, acima de 4,5:1

#### Scenario: Rótulo no botão esmeralda

- **GIVEN** um controle preenchido com `brandEmerald`
- **WHEN** o rótulo é desenhado
- **THEN** a cor do rótulo é `#06281C`

### Requirement: Variação e Rentabilidade

A interface MUST distinguir variação de preço e rentabilidade com proventos.

#### Scenario: Composição das métricas

- **GIVEN** as duas métricas disponíveis
- **WHEN** a tela apresenta seus valores em diferentes larguras
- **THEN** **Variação** é só preço: `Position.variation`, a variação da classe e a variação da carteira. **Rentabilidade** é o retorno total com proventos: `Position.totalReturn` e o retorno da classe. O componente MUST NOT usar o mesmo cromado para os dois.

`CntMetricPill` de variação MUST ser contorno, peso 600, rótulo "Variação" e ícone de direção. `CntMetricPill` de rentabilidade MUST ter fundo na cor do sinal com alfa baixo, barra lateral de 2 px, peso 800 e rótulo "Rentabilidade". A cor do sinal MUST ser `positive` ou `negative` nos dois. Na folha do ativo, a rentabilidade MUST trazer o complemento "com proventos".

Abaixo de 400 px de largura da linha, o rótulo MAY abreviar para "Var." e "Rentab.". Resumo e o cabeçalho de classe MUST usar a palavra inteira. O número "desde Mar/20" MUST manter essa data no rótulo e MUST NOT aparecer só como "Rentab.".

#### Scenario: As duas pílulas na Carteira

- **GIVEN** uma posição com variação e rentabilidade diferentes
- **WHEN** a linha do ativo é desenhada
- **THEN** a pílula de variação é contorno com o rótulo de variação
- **THEN** a pílula de rentabilidade tem fundo suave e o rótulo de rentabilidade
- **THEN** cada uma mostra o seu próprio percentual, com sinal

#### Scenario: Folha do ativo

- **GIVEN** a folha de detalhe de um ativo
- **WHEN** os dois retornos são listados
- **THEN** a rentabilidade aparece como retorno com proventos, separada da variação de preço

#### Scenario: Referência desde março de 2020

- **GIVEN** o hero do Resumo com a série de benchmark carregada
- **WHEN** o retorno de referência é mostrado
- **THEN** o rótulo contém "desde Mar/20"

### Requirement: Figuras tabulares

Todo valor de moeda, percentual, quantidade, preço, câmbio e toda célula numérica de tabela MUST usar `FontFeature.tabularFigures()`. Rótulo de eixo e tooltip de `fl_chart` que mostrem número MUST usar a mesma feature. Texto que não é número MUST NOT ser forçado a figura tabular.

#### Scenario: Coluna de saldo

- **GIVEN** a tabela larga da Carteira
- **WHEN** duas linhas mostram saldos diferentes
- **THEN** os dígitos usam figuras tabulares e alinham à direita na coluna

#### Scenario: Tooltip de gráfico

- **GIVEN** um gráfico de linha ou de barra
- **WHEN** o tooltip mostra um valor
- **THEN** esse valor usa figuras tabulares

### Requirement: Tipografia

A família MUST ser Plus Jakarta Sans, já empacotada. A escala MUST ser:

| Papel | Tamanho | Peso |
| --- | --- | --- |
| Display (patrimônio do hero) | 32 | 800 |
| Título de página | 24 | 800 |
| Seção | 16 | 700 |
| Corpo | 14 | 500 |
| Rótulo | 12 | 600 |
| Legenda | 11 | 500 |
| Valor de KPI | 19 | 800 |

#### Scenario: Fonte do app

- **GIVEN** qualquer tela
- **WHEN** o texto é medido
- **THEN** a família é Plus Jakarta Sans
- **THEN** o patrimônio do hero usa 32 px no peso 800

### Requirement: Densidade, espaçamento e raio

A grade de espaçamento MUST ser de 4 px: 4, 8, 12, 16, 20, 24, 28, 32. O gutter da página MUST ser 16 px abaixo de 900 px e 28 px a partir de 900 px, em Resumo, Carteira, Proventos, Lançamentos e Config. O vão entre cards empilhados MUST ser 16 px. O padding interno do card MUST ser 16 px.

O único breakpoint de layout MUST ser 900 px. Resumo MUST NOT trocar o miolo em 860 px.

Raios MUST ser: poço de ícone 8, controle e item de navegação 12, card 22, hero e folha 24, pílula 999.

#### Scenario: Gutter largo

- **GIVEN** uma janela de pelo menos 900 px
- **WHEN** Config ou Proventos é exibido
- **THEN** o padding da página é 28 px, igual ao do Resumo

#### Scenario: Gutter estreito

- **GIVEN** uma janela abaixo de 900 px
- **WHEN** qualquer uma das cinco seções é exibida
- **THEN** o padding da página é 16 px

### Requirement: Superfície do card

O card MUST usar gradiente vertical de `surfaceElevated` para `surfaceCard` no escuro, e de `#FFFFFF` para `#F8FAFC` no claro.

#### Scenario: Acabamento do card

- **GIVEN** um card em qualquer tema
- **WHEN** a superfície recebe borda e sombra
- **THEN** A borda MUST ser 1 px `borderSubtle`, ou o acento do card a 30% no escuro e 24% no claro quando o card tem acento. A sombra MUST ser preta a 35% com blur 24 e deslocamento vertical 10 no escuro, e `#0F172A` a 8% com blur 24 e deslocamento vertical 8 no claro. O card MUST desenhar um fio de 1 px no topo, em gradiente branco que nasce e morre em zero e chega a 16% no escuro e 90% no claro.

#### Scenario: Fio superior

- **GIVEN** um card no tema escuro ou no claro
- **WHEN** o card é pintado
- **THEN** existe um realce de 1 px ao longo da borda superior

### Requirement: Gráficos e tooltips

Gráficos MUST usar `fl_chart` e MUST pintar nos dois temas sem rede.

#### Scenario: Paleta das séries

- **GIVEN** dados locais de carteira e índices
- **WHEN** o gráfico é desenhado em cada tema
- **THEN** O tooltip MUST seguir o tema: no escuro, fundo `#0B1220` a 95% e texto `textPrimary`; no claro, fundo `surfaceCard`, borda `borderSubtle` e texto `textPrimary`. Raio do tooltip 8. Padding 8 por 4.

A paleta das séries MUST seguir o tema: Carteira `positive`, CDI `warning`, IPCA `negative`, IBOV `#38BDF8` no escuro e `#0369A1` no claro, IFIX `#8B5CF6` no escuro e `#6D28D9` no claro, IVVB11 `#F97316` no escuro e `#C2410C` no claro. No escuro, `positive` é `#10B981`, o mesmo hex de `brandEmerald`. No claro, a linha da Carteira usa `#047857`, porque `#10B981` sobre o canvas claro fica abaixo de 3:1. Barra de provento na meta ou acima MUST ir de `#059669` a `#10B981` no escuro e de `#047857` a `#059669` no claro, para o preenchimento passar de 3:1 sobre o card. Barra abaixo da meta MUST ir de `#1D4ED8` a `#2563EB`. A linha de meta MUST ser tracejada (6, 4) na cor `warning`. Sparkline MUST omitir a grade. Gráfico completo MAY usar linhas horizontais em `borderSubtle` a 40%.

#### Scenario: Tooltip no tema claro

- **GIVEN** o tema claro
- **WHEN** a pessoa toca um ponto do gráfico de rentabilidade
- **THEN** o tooltip usa fundo claro e texto `#0B1220`
- **THEN** o número do tooltip usa figuras tabulares

#### Scenario: Série da carteira

- **GIVEN** o gráfico contra os benchmarks
- **WHEN** a série Carteira está ligada
- **THEN** a linha usa `positive`, distinta de CDI, IPCA, IBOV, IFIX e IVVB11

### Requirement: Componentes do design system

As telas MUST compartilhar componentes, tokens e textos de estado vazio.

#### Scenario: Catálogo visual e de mensagens

- **GIVEN** um componente compartilhado
- **WHEN** a tela apresenta dados, estado vazio ou erro
- **THEN** A implementação MUST oferecer estes widgets em `lib/design_system/`, lendo `CntTheme`:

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
