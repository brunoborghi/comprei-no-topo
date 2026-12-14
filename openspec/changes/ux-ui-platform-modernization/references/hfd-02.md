# HFD-02 — referência visual homologada
Aprovação explícita do mantenedor, 2026-12-14: dashboard HFD-02, iconografia, espaçamentos e contrato visual; sem ajustes adicionais. HFD-01 já aprovado em desktop, tablet/mobile, hierarquia e temas. Esta referência textual e wireframe documentam a composição aprovada; não são uma cópia executável do protótipo HTML original.
## Composição
Desktop: sidebar com marca, Visão geral, Carteira, Análises, Proventos, Lançamentos, Eventos e notícias, Configurações. Header: recolher sidebar, Meu patrimônio, olho/olho fechado, refresh, separador, tema, reticências. Conteúdo: Visão geral, status de dados, seletor de layout e Personalizar.
```text
[Sidebar] | Meu patrimônio                [eye] [refresh] | [theme] [...]
          | Visão geral
          | Status de dados
          | [Executivo v]                         [Personalizar]
          | [Patrimônio] [Rentabilidade] [Proventos]
          | [Evolução patrimonial               1M 3M 6M 1A]
          | [Valor / variação e gráfico                         ]
          | [Alocação por classe] [Benchmarks]
          | [Metas de alocação]   [Próximos eventos]
```
Tablet: rail; mobile: bottom bar Início, Carteira, Análises, Proventos, Mais; patrimônio em largura total, rentabilidade/proventos lado a lado quando espaço permite, demais cards empilhados. Breakpoints 600/1024 dp prevalecem sobre aproximações HTML. Reflow sem truncar valores.
## Contrato visual
Dark canvas #151126, card #231B38, primary #9D7BFF; light canvas #F5F3FF, card #FFFFFF, primary #6335C9. Usar tokens semânticos de assets/brand/v2/tokens.json. IBM Plex Sans local, numerais tabulares, sem tracking negativo excessivo. Superfícies sóbrias, cards radius 12dp, controles 8dp.
space.iconLabel=8dp; space.metricLabel=8dp; space.cardSection=12dp; space.cardPadding=16dp; space.gridGap=16dp; space.pagePadding=24dp (adaptável ao espaço útil).
icon.stroke=1.75dp; ações 20dp, navegação 24dp; alvos mobile >=48dp; Lucide oficial após validação de licença/pacote. Títulos sem sobreposição com menus; texto longo quebra naturalmente.
type.caption=12/18dp; body=14/20dp; pageTitle=26/34dp; financialDisplay=30/40dp. Escala acessível e reflow prevalecem.
## Estados
Máscara inicial ativa sem preferência; ocultar geometria financeira, números e semântica. Edição transacional com adicionar/remover, mover, tamanho, reset, salvar/cancelar. Presets e gestão de layouts conforme specs; exportação mascarada ou real confirmada. Estados sem dados explicativos. Temas sistema/claro/escuro.
## Limitações
Protótipo original HTML/SVG com dados fictícios, fonte fallback, ícones aproximados, persistência em memória; não validado em Flutter. Esta documentação não reproduz pixel a pixel o HTML nem substitui golden tests, testes de contraste, acessibilidade e Design QA. Nenhuma alteração de runtime.
