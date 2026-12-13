# Identidade visual, logo oficial e design system

Change: `add-brand-identity-and-design-system`

Discovery only. Esta pasta é a spec. Nenhum arquivo de `lib/`, `web/`, `android/`, `pubspec.yaml` ou CI entra neste passo.

## Por que agora

O app já parece um wealth screen brasileiro: canvas navy, cards com fio de luz na borda, Plus Jakarta Sans, esmeralda para ganho e cobalto para informação. Essa linguagem está espalhada em hex solto. A sidebar, o hero do Resumo e os tooltips não leem o tema. O tema claro existe e persiste, e ainda assim a sidebar, o hero e vários cinzas continuam desenhados para o escuro. O emblema que o usuário vê na splash, na sidebar e no hero é um quadrado com as letras **CNT**.

Bruno fechou a marca: **Opção 1 — Pico + Ponto no Topo**. Um gráfico de linha branco sobe até um pico, o miolo leva um gradiente azul-esmeralda, e um ponto esmeralda brilha no vértice, sobre o navy `#080E1C`. O nome "Comprei no Topo" fica na marca, sem precisar das iniciais.

Formalizar agora evita três retrabalhos. A marca oficial substitui o CNT em Web (desktop e mobile) e Android de uma vez. Os tokens nomeados substituem o hex repetido. As telas passam a usar os mesmos componentes, em vez de cada página inventar padding, raio e tooltip.

A referência aprovada está em [`assets/logo-reference.jpg`](assets/logo-reference.jpg). Ela é conceito raster. O app usa SVG desenhado a partir dela. O JPEG não entra no binário.

## O que muda para quem usa

- Splash, sidebar, hero, favicon, ícones PWA e ícone Android mostram o pico com o ponto no topo e o nome **Comprei no Topo**.
- Variação (só preço) e Rentabilidade (retorno total, com proventos) deixam de ser duas pílulas iguais com rótulos diferentes.
- Tema claro e tema escuro usam a mesma estrutura, com contraste AA. O escuro continua o padrão.
- Números de dinheiro, percentual e colunas de tabela alinham pela figura tabular, em toda tela.

## Capacidades

| Capacidade | Delta |
| --- | --- |
| `design-system-and-branding` | Nova. Marca, tokens, densidade, contraste, componentes. |
| `portfolio-overview` | Modificada. O shell deixa de exigir o emblema CNT e passa a exigir a marca oficial. |

Cálculo de patrimônio, variação, rentabilidade, benchmarks, importação e logos de ativos não mudam de regra. O design system só passa a desenhá-los com contrato visual.

## Objetivos

1. Publicar a marca **Pico + Ponto no Topo**: anatomia, SVG, tamanhos mínimos, área de respiro, variantes e o conjunto com o wordmark.
2. Fechar a matriz de assets: ícone adaptativo Android (foreground, background, monocromático), favicon e ícones PWA (`192`, `512`, maskable), splash e o bloco de marca da sidebar.
3. Nomear os tokens semânticos de Dark e Light, em cima do que `Pal` já faz, com o campo `#080E1C`, o ponto `#00E599`, o acento `#10B981` e o cobalto `#2563EB`.
4. Diferenciar **Variação** e **Rentabilidade** no componente, sem mexer na fórmula de `Position.variation` e `Position.totalReturn`.
5. Fixar tipo (Plus Jakarta Sans), `FontFeature.tabularFigures()` nos números, grade de 4 px, raios, elevação dos cards e o padrão de `fl_chart`.
6. Listar os widgets que a implementação cria em `lib/design_system/`, como `ThemeExtension`.

## Não-objetivos

- Implementar a marca ou migrar telas nesta change. Isso começa depois do sim do mantenedor.
- Alterar schema do snapshot, cotações, benchmarks, aporte ou metas.
- Segunda linguagem visual, segundo app, login, sync ou analytics.
- Recolorir, cortar ou buscar na rede os logos de `assets/logos/`. Eles continuam no quadrado branco.
- Trocar a navegação (Resumo, Carteira, Proventos, Lançamentos, Config) ou o breakpoint de 900 px do shell.
- Embutir o JPEG de referência no app.

## Critérios de sucesso

A implementação desta change está pronta quando:

- Nenhuma superfície que o usuário vê mostra as letras CNT.
- Splash, sidebar, hero, ícone Android (adaptativo e monocromático) e ícones Web/PWA, inclusive maskable, usam a marca oficial sobre `#080E1C`.
- Dark e Light saem de tokens. Texto corrido, ganho, perda e aviso passam WCAG AA (4,5:1). Ícone informativo passa 3:1.
- Variação e Rentabilidade têm cromado diferente em Resumo, Carteira e na folha do ativo. O rótulo deixa claro qual é qual.
- Moeda, percentual, quantidade, preço e coluna numérica usam figuras tabulares.
- Resumo, Carteira, Proventos, Lançamentos e Config usam o mesmo gutter: 16 px abaixo de 900 px, 28 px a partir de 900 px.
- `flutter analyze` fica limpo. O tema claro e o escuro são revistos no browser e no Android, largo e estreito.

## Defaults propostos

O spec já escreve estes defaults. Qualquer não volta para o spec antes do código. O detalhe e a alternativa estão em `design.md`.

1. O tema escuro continua o padrão. Sidebar e hero permanecem no navy `#080E1C` nos dois temas. O canvas e os cards trocam de verdade no claro.
2. `#00E599` é só o ponto do pico. O acento de interface continua `#10B981` no escuro e `#047857` no texto claro.
3. Rótulo sobre o preenchimento esmeralda usa `#06281C`, porque branco sobre `#10B981` fica em 2,54:1.
4. Empty state: título neutro. Uma segunda linha pode ser seca. Erro, exclusão e importação ficam literais.
5. Favicon de 16 e 32 px usa o pico simplificado, sem o degrau da esquerda. A geometria completa entra a partir de 48 px.
6. O `short_name` do PWA continua **Comprei**.

## Como ler o spec

O formato é o desta árvore, em `openspec/AGENTS.md` e nos specs de baseline: requisito com `MUST` / `MUST NOT`, cenário `GIVEN` / `WHEN` / `THEN`, e a marca `ADDED` ou `MODIFIED`. O texto da change está em pt-BR.
