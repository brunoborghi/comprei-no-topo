## MODIFIED Requirements

### Requirement: Marca oficial Pico + Ponto no Topo

A marca oficial MUST usar o conceito C de assets/brand/v2, preservando a trajetória ascendente, o vale e o ponto destacado. O app MUST NOT exibir CNT como assinatura nem empacotar o JPEG histórico.

#### Scenario: Geometria por tamanho

- GIVEN os SVGs aprovados
- WHEN a marca é rasterizada em 16, 24, 32 e 48 px
- THEN o ponto e o traço permanecem distintos

#### Scenario: Shell e splash

- GIVEN o app em qualquer tema
- WHEN a splash ou o shell é exibido
- THEN o conceito C aparece sem deformação

#### Scenario: Favicon pequeno

- GIVEN um favicon de 16 ou 32 px
- WHEN o navegador carrega a página
- THEN a variante simplificada permanece legível

#### Scenario: Área de respiro

- GIVEN uma assinatura junto a texto
- WHEN o layout reflui
- THEN há respiro de pelo menos um diâmetro do ponto e nenhuma sobreposição

### Requirement: Variantes da marca

Os ativos MUST derivar da mesma geometria v2 com variantes para fundos claros, escuros e monocromáticos.

#### Scenario: Aplicação das variantes

- GIVEN uma superfície de marca
- WHEN o tema muda
- THEN a variante contrasta com o fundo efetivo

#### Scenario: Campo navy no app

- GIVEN um campo navy legado
- WHEN a marca é atualizada
- THEN a versão para fundo escuro preserva a legibilidade sem impor o navy às demais superfícies

#### Scenario: Ícone temático

- GIVEN o Android com ícones temáticos
- WHEN o sistema aplica cor
- THEN a camada monocromática conserva o ponto e a trajetória

### Requirement: Assinatura com o nome

A assinatura MUST manter Comprei no Topo por extenso em IBM Plex Sans local licenciada. Preservar short_name Comprei e nome completo no título, Android e metadados Apple.

#### Scenario: Nome por extenso

- GIVEN a sidebar expandida
- WHEN o usuário amplia o texto
- THEN o nome completo permanece legível sem cortar palavras

### Requirement: Assets de plataforma

Os ícones e splash MUST derivar dos SVGs aprovados em assets/brand/v2. Preservar IDs, assinatura Android, ícones legados e suporte a máscaras.

#### Scenario: Exportação para launchers e navegadores

- GIVEN as variantes v2 validadas
- WHEN os recursos são gerados
- THEN existem mipmaps 48/72/96/144/192, favicons 16/32 e PWA 192/512 normais e maskable

#### Scenario: Ícone adaptativo

- GIVEN um canvas adaptativo de 108 dp
- WHEN o launcher recorta o ícone
- THEN o símbolo cabe na zona segura de 66 dp

#### Scenario: PWA maskable

- GIVEN um ícone maskable
- WHEN a plataforma aplica recorte circular
- THEN o símbolo cabe nos 80% centrais

#### Scenario: Splash escura

- GIVEN o tema escuro
- WHEN o app inicia
- THEN a transição nativa e Flutter mantém o fundo de marca escuro sem clarão branco

### Requirement: Tokens semânticos nos dois temas

CntTheme MUST fornecer tokens de superfície, texto, marca e finanças conforme assets/brand/v2/tokens.json e o contrato HFD-02. O tema inicial MUST seguir o sistema e respeitar preferências explícitas anteriores.

#### Scenario: Paleta por superfície

- GIVEN uma tela em qualquer tema
- WHEN a superfície muda
- THEN o foreground vem do tema efetivo sem hex fixo na tela

#### Scenario: Card no tema claro

- GIVEN tema claro
- WHEN o dashboard é exibido
- THEN o card branco contrasta com o canvas #F5F3FF

#### Scenario: Ganho legível no claro

- GIVEN valor positivo em tema claro
- WHEN o ganho é mostrado
- THEN o token de ganho atende contraste AA e acompanha sinal textual

#### Scenario: Ponto fora do texto

- GIVEN uma ação primária
- WHEN o rótulo é desenhado
- THEN o destaque da marca não substitui a cor de texto

### Requirement: Contraste WCAG AA

O app MUST atender WCAG 2.2 AA em ambos os temas para texto, ícones, controles, foco e gráficos.

#### Scenario: Validação de novas cores

- GIVEN um novo token
- WHEN seu contraste é calculado contra a superfície real
- THEN atinge 4,5:1 para texto normal e 3:1 para texto grande e componentes aplicáveis

#### Scenario: Texto secundário no canvas claro

- GIVEN o canvas claro
- WHEN um subtítulo é exibido
- THEN o texto secundário alcança 4,5:1

#### Scenario: Rótulo no botão esmeralda

- GIVEN um preenchimento esmeralda usado para ganho
- WHEN o controle é desenhado
- THEN o rótulo usa foreground com contraste AA

### Requirement: Tipografia

A tipografia MUST usar IBM Plex Sans local licenciada e figuras tabulares nos números, conforme HFD-02.

#### Scenario: Fonte do app

- GIVEN a escala padrão
- WHEN o dashboard é medido
- THEN legenda 12/18, corpo 14/20, título 26/34 e destaque financeiro 30/40, com reflow quando ampliado

### Requirement: Densidade, espaçamento e raio

O layout MUST seguir adaptive-navigation em 600 e 1024 dp. A densidade inicial confortável MUST respeitar HFD-02, com raios de 8 dp em controles, 12 em cards e 16 em diálogos. Preservar alvos móveis de 48 dp.

#### Scenario: Gutter largo

- GIVEN espaço expandido
- WHEN a página é exibida
- THEN o padding padrão é 24 dp e o intervalo entre cards é 16 dp

#### Scenario: Gutter estreito

- GIVEN largura compacta
- WHEN a página reflui
- THEN o padding se adapta ao espaço disponível sem truncar valores

### Requirement: Superfície do card

Cards MUST usar tokens de superfície e geometria do tema efetivo com hierarquia visual consistente.

#### Scenario: Acabamento do card

- GIVEN um card com conteúdo
- WHEN a densidade confortável está ativa
- THEN o padding interno padrão é 16 dp e o raio é 12 dp

#### Scenario: Fio superior

- GIVEN um card com realce superior
- WHEN o tema muda
- THEN o realce é decorativo e não substitui contraste de texto ou foco

### Requirement: Gráficos e tooltips

Gráficos MUST usar `fl_chart` e MUST pintar nos dois temas sem rede.

#### Scenario: Paleta das séries

- **GIVEN** dados locais de carteira e índices
- **WHEN** o gráfico é desenhado em cada tema
- **THEN** O tooltip MUST seguir o tema: no escuro, fundo `#0B1220` a 95% e texto `textPrimary`; no claro, fundo `surfaceCard`, borda `borderSubtle` e texto `textPrimary`. Raio do tooltip 8. Padding 8 por 4.

A paleta das séries MUST seguir o tema: Carteira `positive`, CDI `warning`, IPCA `negative`, IBOV `#38BDF8` no escuro e `#0369A1` no claro, IFIX `#8B5CF6` no escuro e `#6D28D9` no claro, IVVB11 `#F97316` no escuro e `#C2410C` no claro. O token de ganho é independente da marca. No claro, a linha da Carteira usa `#047857`, porque `#10B981` sobre o canvas claro fica abaixo de 3:1. Barra de provento na meta ou acima MUST ir de `#059669` a `#10B981` no escuro e de `#047857` a `#059669` no claro, para o preenchimento passar de 3:1 sobre o card. Barra abaixo da meta MUST ir de `#1D4ED8` a `#2563EB`. A linha de meta MUST ser tracejada (6, 4) na cor `warning`. Sparkline MUST omitir a grade. Gráfico completo MAY usar linhas horizontais em `borderSubtle` a 40%.

#### Scenario: Tooltip no tema claro

- **GIVEN** o tema claro
- **WHEN** a pessoa toca um ponto do gráfico de rentabilidade
- **THEN** o tooltip usa fundo claro e texto com contraste AA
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
| `CntAppShell` | Sidebar a partir de 1024 dp, rail de 600 a menos de 1024 dp e barra inferior abaixo de 600 dp, bloco de marca, resumo de patrimônio, troca de tema |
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
