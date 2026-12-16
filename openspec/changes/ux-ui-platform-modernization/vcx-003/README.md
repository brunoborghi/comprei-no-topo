# VCX-003 · Componentes financeiros

Base `85304749e815118dc134aee9e2bfa2347e53bf5c03d2b96fb1950b1daa5b88d2` da main. [Build and Validate 456](https://github.com/brunoborghi/comprei-no-topo/actions/runs/49780857881) verde antes da implementação. Código e testes em `0bf99d88ef27ce675a16f28ef44de027538bae7016606123aa430e8a4539ac2a`. VDR-01 a 07 mantidos.

## Contrato de integração

Importe `design_system/design_system.dart`. Preserve a fronteira de privacidade do shell. Dentro da tela, passe somente a decisão de máscara e uma função a CntFinancialScope. Faça leitura, formatação, seleção de séries e construção de ações, tabelas, tooltips e semântica dentro dessa função. Não prepare filhos antecipadamente. O caminho protegido constrói apenas o cartão Dados protegidos. Os construtores legados continuam recebendo valores já autorizados. Nenhum componente consulta AppState.

### VCX-004 · Filtros e ações

```dart
Widget renda(bool masked, WidgetBuilder filtros, WidgetBuilder grafico) =>
    CntFinancialScope(
      masked: masked,
      builder: (context) => CntSectionCard(
        title: 'Renda',
        trailing: filtros(context),
        child: grafico(context),
      ),
    );
```

Use trailing para uma ação curta. Para grupos, use Wrap no corpo com CntTheme.iconGap e controles de pelo menos CntTheme.touchTarget. CntSectionCard.onTap e CntAssetRow.onTap abrem detalhes. Evite ações aninhadas com o mesmo destino. CntEmptyState aceita actionLabel e onAction para recuperação.

### VCX-005 · Apresentação autorizada

```dart
Widget posicao(bool masked, VoidCallback abrir) => CntFinancialScope(
  masked: masked,
  builder: (_) => CntAssetRow(
    ticker: 'DEMO', name: 'Empresa sintética', market: 'B3',
    balance: r'R$ 1.250,00', performance: '+2,50%', onTap: abrir,
    trailing: const CntMetricPill.neutral('Parcial'),
  ),
);
```

- CntAssetRow empilha identidade e saldo abaixo de 600 dp ajustados pela escala de texto. CntAssetLogo usa o catálogo local e monograma neutro. Mantenha ticker adjacente como nome acessível.
- CntKpiCard prioriza title, value, sub e details. Use sub para moeda, período, origem e cobertura. details recebe conteúdo complementar, como Wrap de CntMetricPill.variation e rentability. spark, sparkLabel e progress continuam opcionais.
- CntFinancialValue exige status, value, currency, period, source, coverage e method. A metodologia expande sob demanda. Use zero apenas com comprovação. Para ausência use CntFinancialValue.unavailable com reason visível e sem valor. Use partial com cobertura explícita. Separe received, announced e estimated em itens próprios. O chamador informa o estado e a string localizada. Não derive estado de sinal ou arredondamento.
- CntChartContainer aceita título, contexto em subtitle e child. Use line/bar para tooltips, grid com zero para o eixo essencial e grade sutil somente como decoração. Sparkline aceita label opcional. Ofereça os mesmos pontos em texto para teclado e leitor de tela. ProgressBar recebe fração e marker opcional. A galeria reproduz as cinco cores por tema de income/heatmap.dart sem duplicar a classificação financeira.

## Reprodução e evidências

Execute `flutter run -t lib/main_gallery.dart` em debug e escolha Adicionar exemplo, Componentes financeiros e Mostrar dados. A entrada DEV separada recusa profile/release. Dados fictícios. A entrada pública permanece lib/main.dart.

Flutter Test Linux 3.50.3, Dart 3.14.3, DPR 1, IBM Plex Sans local. Execute `VCX_CAPTURE=/diretorio/existente flutter test test/vcx/components`. Para repetir o antes, copie apenas comparison_test.dart para test/vcx/components na base e remova o argumento novo `featured: true`. [Manifesto SHA-256](SHA256SUMS).

Tema | Antes 390 × 350 | Depois 390 × 350
---|---|---
Claro | [KPI](antes/kpi-light.png) | [KPI](depois/kpi-light.png)
Escuro | [KPI](antes/kpi-dark.png) | [KPI](depois/kpi-dark.png)

Mesma série e valor nos quatro PNG. O valor em destaque (featured) passou de 19 para 26, o padrão continua em 19 com peso 800, a altura fixa deu lugar à altura natural e a série ganhou 48 dp. Em [390 a 200%](depois/390-dark-2x-off.png) o valor ocupa duas linhas sem reticências. A [máscara](depois/390-dark-2x-on.png) remove toda a geometria. [Metodologia e estados](depois/390-light-1x-method.png).

Os demais 36 PNG mostram FinancialSample isolado a 390, 800 e 1440 × 1200, claro/escuro, texto 1x/2x, protegido (on), aberto (off) e metodologia expandida (method). A galeria completa limita o conteúdo a 720 dp. Capturas de viewport não documentam toda a rolagem. A matriz automatizada verifica Tab e Enter, semântica, ausência inclusive fora de cena, alvo de máscara e metodologia de 48 dp, reflow, cinco faixas distintas e contraste de texto de 4,5:1 nas faixas e tokens sobre as duas superfícies. Não constitui auditoria integral de WCAG ou TalkBack.

## Validação e limites

- Formatação dos 13 Dart alterados, analyze, 18 testes de componentes e OpenSpec strict aprovados. A primeira suíte completa apontou mudança de tamanho do KPI e 0,68% de pixels nos dois goldens da galeria. A comparação mostrou a nova ação abaixo dos controles. A ação agora acompanha o exemplo criado e a variante padrão preserva a tipografia. Nenhum golden atualizado.
- Web release com recursos locais e sem verificação opcional de Wasm. Marcadores da galeria ausentes em main.dart.js. Android DEV local interrompido por falta do Android SDK. Conferir o passo Android DEV APK do CI da PR. Sem aparelho, validação por TalkBack ou captura nativa.
- A cobertura visual se limita aos componentes sintéticos. As sete telas, shell, navegação, modelos, persistência, analytics e fórmulas ficam intactos.
