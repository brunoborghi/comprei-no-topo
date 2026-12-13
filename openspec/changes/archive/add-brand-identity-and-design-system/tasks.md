# Tarefas — identidade visual e design system

Implementar só depois do sim nesta proposal. A ordem é a ordem do trabalho. Cada item fecha um pedaço verificável da spec. Nada aqui altera cálculo de carteira.

## 1. Marca vetorial

- [x] Redesenhar `assets/brand/logo-mark.svg` à mão, com a linha de centro medida em `design.md` (ombro, vale, pico, duas bases, traço ~10% da altura, pontas redondas).
- [x] Pintar o miolo em dois gradientes (trilha navy-teal e triângulo interno esmeralda) e o ponto `#00E599` com brilho, sobre o campo `#080E1C`.
- [x] Comparar o SVG lado a lado com `assets/logo-reference.jpg`. Ajustar até o pico, o degrau e o ponto baterem com a referência. Não usar traço automático do JPEG.
- [x] Exportar a variante de traço `#080E1C` sobre transparente e as duas silhuetas monocromáticas.
- [x] Exportar `assets/brand/logo-mark-simple.svg` sem o degrau da esquerda, para 16 e 32 px.
- [x] Confirmar a área de respiro de um diâmetro do ponto no `viewBox`.

## 2. Ícones de plataforma e splash

- [x] Gerar e commitar os PNG a partir do SVG, sem pacote novo: favicon 16 e 32, PWA 192 e 512, maskable 192 e 512 com a marca dentro do círculo central de 80%.
- [x] Atualizar `web/manifest.json`: `background_color` e `theme_color` `#080E1C`, `short_name` "Comprei". Apontar o apple-touch-icon para o ícone novo.
- [x] Criar o ícone adaptativo Android: background `#080E1C`, foreground com pico e bases dentro da zona de 66 dp, camada `monochrome`. Gerar mipmaps mdpi 48 até xxxhdpi 192.
- [x] Trocar a splash nativa de branco para `#080E1C` com a marca centrada, no drawable claro e no noturno.
- [x] Revisar o launcher (máscara circular) e o maskable: as duas bases e o ponto continuam visíveis.

## 3. Tokens

- [x] Criar `CntTheme` (`ThemeExtension`) em `lib/design_system/cnt_theme.dart` com os pares Dark e Light da spec, inclusive `textOnEmerald`, `sidebarMuted` e o degrau claro das cores de classe.
- [x] Ligar `buildTheme` ao `CntTheme`. Manter `Pal` como delegação enquanto houver tela antiga.
- [x] Tema escuro segue o padrão quando não há preferência salva. A troca pela sidebar e por Config continua persistindo.
- [x] Medir de novo qualquer hex que precise mudar e registrar o contraste no comentário do token. Texto ativo fica em 4,5:1. Ícone e traço ficam em 3:1.
- [x] `brandEmeraldBright` (`#00E599`) não entra em texto de UI.

## 4. Widgets

- [x] `CntAppShell`: breakpoint 900 px, conjunto marca + "Comprei no Topo", subtítulo demo ou local, patrimônio com a meta de `targetPatrimony`, navegação atual, troca de tema. Sem as letras CNT.
- [x] `CntSectionCard` com a receita de elevação, raio 22 e fio superior.
- [x] `CntKpiCard` com valor em `FontFeature.tabularFigures()`.
- [x] `CntMetricPill` com os cromados de variação (contorno, peso 600) e rentabilidade (fundo suave, barra de 2 px, peso 800). Abreviação "Var." / "Rentab." só abaixo de 400 px na linha.
- [x] `CntAssetLogo` reaproveita `lib/logos.dart`: quadrado branco, sem tintura, monograma offline, sem rede.
- [x] `CntChartContainer` com tooltip do tema, paleta de séries e figuras tabulares no eixo e no tooltip.
- [x] `CntEmptyState` com título factual e segunda linha opcional, sem piada em erro ou prejuízo.
- [x] Widget test: a pílula de variação e a de rentabilidade expõem rótulos diferentes para o mesmo sinal; o shell não contém o texto CNT.

## 5. Migração das telas

Uma tela por vez. A tela migrada usa gutter 16 / 28 no breakpoint de 900 px, padding de card 16 px e tokens, sem hex de superfície, texto, borda ou tooltip.

- [x] Splash Flutter: marca oficial, nome, campo `#080E1C` enquanto o tema ainda não carregou, progresso em `brandEmerald`.
- [x] Resumo: hero no gradiente de marca nos dois temas, marca no lugar do CNT, KPI, gráficos e o rótulo "desde Mar/20". O miolo largo/estreito passa de 860 px para 900 px.
- [x] Carteira: pílulas de Variação e Rentabilidade, tabela com figuras tabulares, logos intactos.
- [x] Proventos: barras na paleta da spec, tooltip do tema, empty state.
- [x] Lançamentos: lista, folha e empty state.
- [x] Config: gutter largo, switch de tema, sem hex solto.
- [x] Folha do ativo: "Variação" e "Rentabilidade" com o complemento "com proventos".
- [x] Remover o widget `Logo` de CNT quando a última chamada sumir. Remover a delegação de `Pal` quando a última tela sair.

## 6. Verificação visual

- [x] `flutter analyze` limpo.
- [x] Web, tema escuro e tema claro, em viewport de pelo menos 900 px e abaixo de 900 px: Resumo, Carteira, Proventos, Lançamentos, Config.
- [x] Conferir contraste dos números de ganho, perda e aviso no card claro e no card escuro.
- [x] Conferir que Variação e Rentabilidade se distinguem na Carteira e na folha, e que "desde Mar/20" mantém a data.
- [x] Android: splash `#080E1C` (sistema claro e escuro), launcher circular com as bases inteiras, ícone monocromático.
- [x] Demo rotulada como demo na sidebar e no hero. Snapshot local rotulado como local. Meta da sidebar igual à meta configurada, inclusive quando não é R$ 1 mi.
- [x] Nenhum JPEG de referência em `assets/` do app. Logos de ativo seguem offline.

## 7. Arquivo da change

- [x] Dobrar os deltas em `openspec/specs/design-system-and-branding/spec.md` e no requisito de shell de `openspec/specs/portfolio-overview/spec.md`.
- [x] Atualizar as diretrizes de design em `openspec/project.md`: marca oficial no lugar do CNT, tokens e a regra de contraste do tema claro.
- [x] Mover esta pasta para `openspec/changes/archive/add-brand-identity-and-design-system/`, deixando `openspec/changes/archive/.gitkeep` no lugar.
