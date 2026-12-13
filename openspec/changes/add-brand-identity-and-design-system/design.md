# Design — Pico + Ponto no Topo e o design system

A spec normativa está em `specs/design-system-and-branding/spec.md` e no delta de `portfolio-overview`. Este arquivo é o porquê: o que o código faz hoje, como a marca foi medida, e o que o Bruno confirma antes da implementação.

![Opção 1 — Pico + Ponto no Topo](assets/logo-reference.jpg)

## Ponto de partida

O visual que vale a pena manter já está em `lib/theme.dart` e `lib/widgets.dart`.

- `Pal` é um `ThemeExtension` com canvas `#060B16`, card `#0D1526`, elevado `#131E35`, borda `#1C2840`, texto `#E2E8F0` e dois cinzas. O claro existe: canvas `#F2F5FA`, card branco, texto `#0F172A`.
- Acentos soltos: esmeralda `#10B981`, cobalto `#2563EB`, ouro `#F59E0B`, rosa `#F43F5E`, violeta `#8B5CF6`, ciano `#06B6D4`, laranja `#F97316`, âmbar `#EAB308`. As classes em `classMeta` usam esses hex.
- Plus Jakarta Sans está empacotada nos pesos 400 a 800. `numStyle` e a constante `tnum` aplicam `FontFeature.tabularFigures()`.
- `AppCard` já tem o card certo: gradiente, sombra, borda e um fio de luz de 1 px no topo. `KpiCard`, `Pill`, `DeltaPill`, `AssetLogo` e `Sparkline` são o embrião dos widgets novos.
- O tema padrão é escuro (`ThemeMode.dark` em `lib/state.dart`). A escolha persiste no snapshot. O shell troca em 900 px.

O que a implementação limpa, porque hoje foge do `Pal`:

| Onde | O que está solto |
| --- | --- |
| `Logo` em `lib/main.dart` | Quadrado esmeralda→cobalto com as letras CNT. Splash, sidebar e hero usam esse widget. |
| `_Sidebar` | Gradiente `#080E1C` → `#0A1428` e texto branco nos dois temas. O rótulo MENU e o status de cotação usam `#52627F` (3,13:1 sobre `#080E1C`, abaixo de AA). A meta está escrita como "R$ 1 mi" enquanto a barra usa `targetPatrimony`. O subtítulo diz "Carteira local" também na demo. |
| `_Hero` em `lib/pages/resumo.dart` | Gradiente `#0A1630` → `#0F2A5F` → `#0B3B4A` fixo, com o CNT. É um cartaz de marca, e o tema claro não tem versão dele. |
| Tooltips de `fl_chart` | Fundo `#0B1220` e texto `#A5B4CF` também no tema claro, em Resumo, Proventos, Rentabilidade e no `Sparkline`. |
| `AppCard`, `ProgressBar` | `#111B30`, `#FAFBFE`, trilho `#1E293B` / `#E8EDF5`. |
| Páginas | Resumo e Carteira usam gutter 28 no largo. Config, Proventos e Lançamentos ficam em 16. Resumo ainda troca o miolo em 860 px, e o shell em 900. |
| `DeltaPill` | Variação e Rentabilidade compartilham contorno, peso e ícone. Só o prefixo muda ("Var." / "Rentab."). Na folha do ativo os rótulos já são "Variação (preço)" e "Rentabilidade (c/ proventos)". |
| Ícones de plataforma | Launcher Android é o mipmap padrão do Flutter, sem XML adaptativo. A splash nativa é branca (`launch_background.xml`). O manifest web usa `#070D19`, ao lado do navy da marca. Favicon e PWA ainda são o ícone genérico. |
| Contraste no claro | `#10B981` sobre branco é 2,54:1. `#F59E0B` é 2,15:1. `#F43F5E` é 3,67:1. Branco sobre `#10B981` é 2,54:1. O cinza `#94A3B8` sobre branco é 2,56:1. `#64748B` sobre o canvas escuro é 4,13:1. |

A fórmula não entra neste desenho. Variação continua `preço atual / preço médio − 1`. Rentabilidade continua o retorno do snapshot com proventos, ajustado pelo preço desde a gravação (`Position.totalReturn`).

## Marca

### Anatomia

Medido no JPEG de 1024×1024. O traço branco ocupa x 170–853 e y 369–691 (684×323). A espessura do traço é 33 px, com ponta e junção arredondadas. O pico fecha em cerca de (544, 378).

A linha, no centro do traço, nesta ordem:

| Ponto | Pixel no JPEG | Papel |
| --- | --- | --- |
| (186, 675) | ponta esquerda | início da base, cap redondo |
| (236, 675) | canto esquerdo | a base dobra e sobe |
| (345, 528) | ombro | degrau do gráfico |
| (389, 581) | vale | recuo curto |
| (544, 378) | pico | vértice |
| (786, 675) | canto direito | a rampa longa encontra a base |
| (837, 675) | ponta direita | fim da base |

O ponto sólido tem cerca de 51 px de diâmetro, centro (544, 348), então o miolo do círculo fica um pouco acima do traço e encosta no pico. O pixel mais quente do brilho é `#01FE8A`: é o bloom, não uma segunda cor. A cor do disco é `#00E599`, com um radial que some no navy. O brilho do JPEG sobe até perto de y 282.

O miolo tem duas camadas. O polígono grande vai do teal escuro à direita (`#041022` / `#0A2348`) para um teal no centro (`#067580` na base). Um triângulo interno, com vértice sob o pico (amostra `#08D997` perto de (540, 520)) e base junto à base do traço, carrega o esmeralda. O traço branco por cima é o gráfico. O triângulo interno é o "pico" luminoso. O ponto é o "no topo".

O campo do JPEG amostra em torno de `#040B22`. O token do produto, já usado no topo da sidebar, é `#080E1C`. Ícone, splash e sidebar usam `#080E1C` para serem o mesmo navy.

A marca é deitada, proporção do traço cerca de 2,1:1. O CNT de hoje é um quadrado de 40 px. Trocar um pelo outro dentro do mesmo quadrado esmaga o pico. No app a marca é larga (altura 32–40 px na sidebar, largura ~2,1×). O ícone de plataforma é que coloca essa marca larga no centro de um quadrado navy.

### Construção SVG

Um arquivo-mestre, desenhado à mão a partir da tabela acima e comparado com o JPEG. Vetorizar o JPEG por traço automático produz caminho sujo. O JPEG não é asset de runtime.

- `viewBox` com a área de respiro incluída (um diâmetro do ponto de cada lado).
- Um `path` fechado para o miolo, com os dois gradientes (trilha escura e triângulo interno).
- Um `path` aberto para o gráfico, `stroke="#FFFFFF"`, `stroke-width` ≈ 10% da altura do traço, `stroke-linecap="round"`, `stroke-linejoin="round"`.
- Círculo do brilho (radial `#00E599` → transparente) e círculo sólido `#00E599` por cima.
- Sem filtro que dependa de raster no tamanho de UI. O brilho pode ser um segundo círculo com alfa, para o SVG ficar nítido em 16 px e em 512 px.
- Variante simplificada para ≤32 px: bases, duas rampas, pico e ponto. O ombro e o vale saem.

### Tamanhos mínimos

| Uso | Altura do traço | Geometria |
| --- | --- | --- |
| Favicon 16 e 32 | o lado do ícone | simplificada |
| Sidebar | 32 a 40 px | completa, larga |
| Splash Flutter | ~72 px de largura útil no pico, marca larga | completa |
| Ícone de app | dentro da zona segura | completa, centrada no quadrado navy |

Abaixo de 16 px a marca não é usada.

### Variantes

A canônica (traço branco, ponto `#00E599`, campo `#080E1C`) é a única dentro da sidebar, do hero, da splash e dos ícones. A variante de traço `#080E1C` sobre fundo transparente fica reservada a superfície branca fora desses campos (listing, documento). As monocromáticas são silhueta de um alfa só, para o ícone temático do Android 13 e para impressão numa tinta.

### Conjunto com o nome

Plus Jakarta Sans 800, tracking apertado como o título atual da sidebar (−0,3). O texto é **Comprei no Topo**, com "no" minúsculo, igual ao título do `MaterialApp` e ao rótulo Android.

- Sidebar (240 px): marca larga, 12 px de vão, nome numa linha, subtítulo em `sidebarMuted` 11 px. O subtítulo segue a regra do hero: demo ou carteira local.
- Splash: marca centrada, nome abaixo, indicador esmeralda.
- O nome não quebra no meio da palavra. Se faltar largura, a marca encolhe antes do texto.

## Matriz de assets

| Destino | Arquivo na implementação | Regra |
| --- | --- | --- |
| Mestre | `assets/brand/logo-mark.svg` | Geometria completa |
| Favicon | `assets/brand/logo-mark-simple.svg`, `web/favicon.png` | 16 e 32, sem o degrau |
| PWA | `web/icons/Icon-192.png`, `Icon-512.png` | Campo `#080E1C`, marca centrada |
| PWA maskable | `Icon-maskable-192.png`, `Icon-maskable-512.png` | Conteúdo no círculo central de 80%; navy até a borda |
| Apple touch | link já existente em `web/index.html` | Passa a apontar para o ícone de 192 da marca |
| Android adaptativo | `mipmap-anydpi-v26/ic_launcher.xml` | Background `#080E1C`; foreground na zona de 66 dp de um canvas de 108 dp; `monochrome` com a silhueta |
| Mipmap legado | mdpi 48 até xxxhdpi 192 | Mesma arte, para launcher antigo |
| Splash nativa | `drawable/launch_background.xml` e a versão v21 | `#080E1C` nos dois, no lugar do branco |
| Splash Flutter | `_Splash` | Marca + nome + progresso `brandEmerald` |
| Manifest | `web/manifest.json` | `background_color` e `theme_color` `#080E1C`; `short_name` "Comprei" |
| Bloco in-app | `CntAppShell` | Conjunto horizontal descrito acima |

Os PNG são gerados do SVG e commitados. Sem pacote novo de ícone: o build segue offline, como o resto dos assets.

O ícone adaptativo e o maskable cortam cantos. As bases do pico são largas. O desenho do foreground deixa as duas bases dentro da zona segura. O que pode ser cortado é navy.

## Tokens

`CntTheme extends ThemeExtension<CntTheme>` substitui o papel do `Pal`. Na migração, `Pal` pode ler o `CntTheme` para as telas que ainda não mudaram. No fim, tela nova não instancia `Pal` nem o `Logo` de CNT.

Os hex e os pares de contraste estão na spec. A escolha de cada um:

- `surfaceCanvas` escuro permanece `#060B16`. É o canvas atual e separa a página da sidebar `#080E1C`.
- `surfaceCanvas` claro vai a `#F4F7FB` (hoje `#F2F5FA`). Um passo mais limpo, ainda frio, para conversar com a tinta `#0B1220`.
- `sidebarBg` é `#080E1C` nos dois temas. A marca foi desenhada para esse campo. Uma sidebar clara pede a variante de traço navy dentro do produto e fica como pergunta aberta, não como default.
- `positive` no claro é `#047857` (5,48:1 no branco, 5,10:1 em `#F4F7FB`). `#10B981` no branco fica em 2,54:1. No escuro, `#10B981` sobre o card é 7,18:1 e permanece.
- `negative` no claro é `#BE123C` (5,85:1 no canvas claro). `#F43F5E` no card escuro é 4,96:1 e permanece no escuro.
- `warning` no claro é `#B45309` (4,67:1 no canvas). O ouro `#F59E0B` continua no escuro (8,49:1 no card) e nas linhas de meta, onde o traço é grande.
- `textOnEmerald` `#06281C` sobre `#10B981` é 6,23:1. Branco sobre o mesmo verde é 2,54:1. O botão "Comprar" e as pílulas preenchidas trocam o branco por essa tinta. O verde continua luminoso.
- `textSecondary` claro sobe de um cinza que falha AA para `#334155` (9,64:1 em `#F4F7FB`). O papel de "faint" abaixo de 4,5:1 sai do texto ativo. Controle inativo pode usar `textSecondary`.
- `sidebarMuted` `#94A3B8` sobre `#080E1C` é 7,51:1 e substitui o `#52627F` do MENU e do status de cotação.
- Cobalto como texto pequeno: `#60A5FA` no escuro (7,17:1 no card) e `#1D4ED8` no claro (6,70:1 no branco). `#2563EB` no card escuro é 3,53:1, suficiente para ícone e traço, curto para texto corrido.

Cores de classe no escuro ficam como estão. No claro, ícone e barra descem um degrau para passar de 3:1 (a maior parte também passa de 4,5:1):

| Classe | Escuro, igual a `classMeta` | Claro |
| --- | --- | --- |
| FIIs | `#2563EB` | `#1D4ED8` |
| Ações BR | `#10B981` | `#047857` |
| Renda Fixa | `#F59E0B` | `#B45309` |
| Previdência | `#8B5CF6` | `#6D28D9` |
| Stocks EUA | `#06B6D4` | `#0E7490` |
| Tesouro Direto | `#F97316` | `#C2410C` |
| BDRs | `#F43F5E` | `#BE123C` |
| Cripto | `#EAB308` | `#A16207` |

O nome da classe usa `textPrimary`. A nota em estrela usa `warning`, não o ouro fixo, para o tema claro passar AA.

## Variação e Rentabilidade

Hoje as duas grandezas já existem no modelo e já aparecem lado a lado. O olho não separa uma da outra: o `DeltaPill` é o mesmo, e na linha estreita os rótulos encolhem para "Var." e "Rentab." antes de a pessoa aprender a diferença.

O cromado proposto guarda o sinal na cor (esmeralda / rosa, nos tokens `positive` e `negative`) e guarda o tipo da métrica na forma:

- **Variação** — contorno, peso 600, ícone `north_east` ou `south_east`, rótulo "Variação". É o movimento de preço contra o preço médio.
- **Rentabilidade** — fundo do sinal com alfa baixo, barra de 2 px na esquerda, peso 800, rótulo "Rentabilidade". Na folha do ativo, a linha de apoio diz "com proventos". É `totalReturn`.

"Var." e "Rentab." só cabem quando a linha tem menos de 400 px. Resumo e o cabeçalho da classe escrevem a palavra inteira. O retorno de referência do hero continua com a data: "desde Mar/20". Ele é a série do arquivo de benchmarks, não a rentabilidade de uma posição, e o rótulo não pode perder a data.

## Tipografia

Plus Jakarta Sans, sem família nova. A escala nomeada evita título de 15 px na sidebar, 20 px no hero e 24 px na Config como três sistemas.

Display 32/800 é o patrimônio do hero (já é 32). Título de página 24/800 (Config já usa 24). Seção 16/700 (o `SectionHeader` já usa 16). KPI 19/800 (o `KpiCard` já usa 19). Corpo 14, rótulo 12, legenda 11.

`FontFeature.tabularFigures()` é obrigatório em moeda, percentual, quantidade, preço, câmbio, célula numérica, eixo e tooltip. `numStyle` já faz isso. A migração passa a ser a regra, não um opt-in por tela. Prosa e nome de ativo ficam proporcionais.

## Espaçamento, raio, elevação

Grade de 4 px. O que já cai na grade permanece: gutter largo 28, gutter estreito 16, vão 16. O que foge é puxado na migração: padding de card 18 ou 14 vira 16; vão vertical de 14 entre blocos do Resumo estreito vira 16; input com raio 14 vira 12.

Um breakpoint só, 900 px. O `LayoutBuilder` do Resumo que usa 860 passa a usar 900, alinhado ao shell, à tabela da Carteira e ao spec de portfolio.

Raios que já definem a cara do app ficam nomeados, para a próxima tela não inventar 9, 10, 26:

- 8 no poço de ícone
- 12 no controle e no item da sidebar (hoje 12 no item, 14 no input)
- 22 no card (hoje 22)
- 24 no hero e na folha (hoje 24 e 26)
- 999 na pílula

Elevação é a receita atual do `AppCard`, agora como regra: gradiente vertical, borda de 1 px, sombra (escuro: preto 35%, blur 24, y 10; claro: `#0F172A` a 8%, blur 24, y 8) e o fio branco de 1 px no topo (pico 16% no escuro, 90% no claro). Acento opcional no KPI, radial no canto, como o `glow` que já existe.

## Gráficos

`fl_chart` continua. O `CntChartContainer` entrega padding, título e o tooltip do tema, para Resumo, Proventos e Rentabilidade pararem de copiar `getTooltipColor`.

Tooltip escuro: `#0B1220` a 95%, texto `textPrimary`, raio 8, padding 8×4, figuras tabulares. Tooltip claro: card branco, borda `borderSubtle`, texto `#0B1220`. O tooltip claro é a correção do hex fixo. O número não fica branco sobre um balão que assumia fundo escuro.

Séries, estáveis:

| Série | Escuro | Claro |
| --- | --- | --- |
| Carteira | `#10B981` | `#047857` |
| CDI | `#F59E0B` | `#B45309` |
| IPCA | `#F43F5E` | `#BE123C` |
| IBOV | `#38BDF8` | `#0369A1` |
| IFIX | `#8B5CF6` | `#6D28D9` |
| IVVB11 | `#F97316` | `#C2410C` |

`#38BDF8` sobre branco é 2,14:1. No claro, IBOV desce para `#0369A1` (5,93:1), senão a linha some. IFIX e IVVB11 seguem o mesmo degrau das classes.

Barra de provento na meta ou acima: `#059669` → `#10B981` no escuro, e `#047857` → `#059669` no claro (o topo `#10B981` sobre branco fica em 2,54:1). Abaixo da meta: `#1D4ED8` → `#2563EB` nos dois temas, porque o cobalto já passa de 3:1 no branco. Linha de meta tracejada 6/4 em `warning`. Sparkline sem grade, área do traço em 35% até zero, como o `Sparkline` já faz. Gráfico completo pode usar horizontal em `borderSubtle` a 40%.

## Componentes

Tudo em `lib/design_system/`, na fase de implementação. Nenhum desses arquivos nasce nesta change.

| Widget | Substitui | Contrato curto |
| --- | --- | --- |
| `CntAppShell` | `HomeShell` + `_Sidebar` | 900 px, marca oficial, meta real, subtítulo demo/local, navegação atual, troca de tema |
| `CntKpiCard` | `KpiCard` | Valor em `numStyle`, ícone no poço, sparkline ou barra, altura estável |
| `CntMetricPill` | `Pill` + `DeltaPill` | Neutra, positiva, negativa, aviso, variação, rentabilidade |
| `CntAssetLogo` | `AssetLogo` + `TickerBadge` | Quadrado branco, sem tintura, monograma se faltar arquivo, sem rede |
| `CntSectionCard` | `AppCard` + `SectionHeader` | Cabeçalho, acento opcional, fio superior |
| `CntChartContainer` | blocos de chart copiados | Tooltip do tema, paleta nomeada |
| `CntEmptyState` | texto solto "Nenhum lançamento." | Ícone, título factual, uma linha opcional |

`CntAssetLogo` não mexe na tabela de `lib/logos.dart` nem nos 37 arquivos. O requisito de logos em `holdings-and-rebalancing` continua valendo: PETR4 offline mostra o SVG, ticker desconhecido vira monograma.

## Decisões para o Bruno

Os defaults já estão escritos na spec. Um não em qualquer item abaixo edita a spec antes do código.

1. **Escuro como padrão, sidebar navy nos dois temas.** O canvas, os cards e as tabelas trocam no claro. Sidebar e hero ficam em `#080E1C`, que é o campo da marca. A alternativa é uma sidebar clara com a variante de traço navy. Isso pede um segundo desenho dentro do app e muda o cartaz do hero.

2. **`#00E599` só no ponto.** O acento de UI permanece `#10B981` no escuro e `#047857` no texto claro. Levar `#00E599` para botão e número deixa o claro em 1,66:1 sobre branco.

3. **Rótulo escuro no preenchimento esmeralda.** `#06281C` sobre `#10B981` (6,23:1). A alternativa é branco sobre `#047857` (5,48:1), mais "botão" e menos luminoso. A recomendação é a primeira: o verde da marca continua aceso e o texto passa AA.

4. **Tom do empty state.** Título factual ("Nenhum lançamento."). Uma segunda linha pode ser seca ("Nada lançado neste ativo."). Sem trocadilho com prejuízo, meta ou dado que faltou. Erro de importação, exclusão e cotação bloqueada continuam literais. A alternativa é proibir também a segunda linha.

5. **Favicon simplificado.** 16 e 32 px perdem o degrau da esquerda. A geometria completa entra a partir de 48 px. A alternativa é forçar o desenho inteiro e aceitar o ombro borrado no favicon.

6. **`short_name` do PWA.** Continua "Comprei", como o manifest de hoje. "Topo" sozinho perde o nome.

## Fora deste desenho

Cálculo, snapshot, cotações, benchmarks, aporte, metas e a lista de logos de ativos. A navegação e o breakpoint de 900 px. Pacote novo. O JPEG dentro do binário.
