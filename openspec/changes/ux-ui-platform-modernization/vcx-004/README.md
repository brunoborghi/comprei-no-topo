# VCX-004 · Interações compartilhadas

[PR #32](https://github.com/brunoborghi/comprei-no-topo/pull/32) integrada em `992abcb7d135a5fd26fa91a98aff3384474e4d6dbb56650aa500290b1cf5ad13`. [CI da main](https://github.com/brunoborghi/comprei-no-topo/actions/runs/49786709369) verde antes da edição. A branch já apontava para a mesma revisão e `git merge --ff-only origin/main` confirmou a sincronização.

Implementação e imagens em `b326859ffbd324792f5538ed720167604b1b4f87c58216dc2b49cf6433e6ebc4`. [Build por SHA](https://github.com/brunoborghi/comprei-no-topo/actions/runs/49789923951). Referências [HFD-02](../references/hfd-02.md), [revisão final](../references/final-review.md) e [refinamento](../references/refinement-03.md).

## Consumo na VCX-005

Importe `design_system/design_system.dart`. Mantenha o controlador de busca no State da tela, descarte-o em dispose e conserve seleção e filtros durante mudanças de largura. Cada chave deve ser estável e pertencer ao mapa de opções. Exemplo dentro de um State com `masked`, `busca` (TextEditingController), `classes` (Set de String), `aba` e `meses` (int).

```dart
CntFinancialScope(
  masked: masked,
  builder: (context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CntSearch(controller: busca, onChanged: (_) => setState(() {})),
      CntFilters<String>(
        options: const {'A': 'Ações', 'F': 'Fundos'},
        value: classes,
        onChanged: (v) => setState(() => classes = v),
      ),
      CntTabs<int>(
        options: const {0: 'Agenda', 1: 'Documentos', 2: 'Notícias'},
        value: aba,
        onChanged: (v) => setState(() => aba = v),
      ),
      CntTabs<int>.periods(
        options: const {1: '1M', 3: '3M', 6: '6M', 12: '1A'},
        value: meses,
        onChanged: (v) => setState(() => meses = v),
      ),
      painelAtivo(aba, meses, classes, busca.text),
    ],
  ),
)
```

- Construa somente o painel ativo. O shell continua responsável por desmontar a árvore financeira e os overlays ao mascarar. Preserve a origem da intenção de navegação, inclusive notificações repetidas, sem inferir a rota pelo índice das abas.
- CntSearch emite também a string vazia ao limpar. CntFilters conta opções aplicadas e mostra o resumo na ordem do mapa. Limpar muda o rascunho. Aplicar entrega um novo Set imutável. Cancelar, Escape e retorno descartam a edição.
- CntTabs e CntTabs.periods usam botões com seleção anunciada, Tab e Enter. CntActions distribui ações em linhas com espaçamento iconGap e mínimo de 48 dp. Para uma ação curta, use trailing de CntSectionCard. Para grupos, use o corpo e permita rolagem vertical.
- Use DashboardEditor(layouts, copy: true) para duplicar e DashboardEditor(layouts) para editar. O resultado da rota é Layouts ou null ao cancelar. Subir e Descer substituem o gesto de arrastar por teclado. Expandir e Reduzir alteram a largura. Restaurar exige confirmação e só altera o rascunho. A integração mantém a gravação no chamador. O contrato INT-002 de df58d245b2c835dfc8e1dc15490d3d89628c7c6354293f2aa6761b8e9311a697 reserva layout.dart, preferências e migração à INT. Nenhum adaptador paralelo.
- Execute `flutter run -t lib/main_gallery.dart` em debug. Escolha Adicionar exemplo → Interações → Mostrar dados → Personalizar. LayoutEditorForm reutiliza o editor em memória. A galeria demonstra seleção e filtragem sintéticas, sem cálculo financeiro. A adoção nas sete telas e a substituição de seletores locais ficam com VCX-005.

## Evidência visual

Flutter Test Linux 3.50.3, Dart 3.14.3, IBM Plex Sans local, DPR 1. Os pares mostram o mesmo preset Analítico com 11 widgets, sem máscara, altura 960. Os controles novos foram renderizados isoladamente com altura 1500. O canto superior direito contém a faixa de debug do harness. Não há equivalente anterior dos novos controles.

Largura e texto | Editor antes | Editor depois | Interações
---|---|---|---
390 claro 200% | [PNG](antes/editor-390-light-2.0.png) | [PNG](depois/editor-390-light-2.0.png) | [PNG](depois/patterns-390-light-2.0.png)
800 escuro 100% | [PNG](antes/editor-800-dark-1.0.png) | [PNG](depois/editor-800-dark-1.0.png) | [PNG](depois/patterns-800-dark-1.0.png)
1440 escuro 200% | [PNG](antes/editor-1440-dark-2.0.png) | [PNG](depois/editor-1440-dark-2.0.png) | [PNG](depois/patterns-1440-dark-2.0.png)

[Manifesto dos 36 PNG](SHA256SUMS). Para reproduzir, execute `VCX_CAPTURE=/tmp/depois flutter test test/vcx/interactions`. Para o antes copie somente editor_test.dart na mesma pasta de um checkout da base e execute com VCX_CAPTURE=/tmp/antes. Verifique com `sha256sum -c SHA256SUMS` nesta pasta.

## Validação

Matriz dos controles em 390, 599, 600, 800, 899, 900, 1023, 1024 e 1440 dp, temas claro e escuro, escala 100% e 200%, máscara ligada/desligada. Testes de toque, teclado, semântica de seleção, rascunho e ausência de resultados offstage. A suíte de navegação e privacidade existente cobre rotas, Mais, retorno, links e notificações. Os goldens da galeria detectaram deslocamento do conteúdo inicial. O acesso a Interações passou ao grupo de exemplos e os arquivos de referência foram preservados.

Contraste sRGB dos tokens, claro/escuro respectivamente. Texto sobre cartão 18,42/14,90. Texto selecionado sobre primary 7,28/5,89. Primary sobre cartão 7,28/5,22. A medição cobre esses pares em repouso. Faltam inspeção em dispositivo, TalkBack e medição de todas as sobreposições de foco e pressão.

Format sem diferenças nos sete Dart e analyze sem apontamentos. Suíte completa com 241 testes aprovada, seguida de 14 testes de interação aprovados após acrescentar verificação de retorno do foco e redimensionamento contínuo. OpenSpec validate --all --strict aprovou 10 itens. Web release JavaScript com --no-web-resources-cdn e --no-wasm-dry-run concluída. Marcador cnt-gallery-dev-only ausente em main.dart.js. A tentativa local de flutter build apk --debug --split-per-abi parou por ausência do Android SDK. Consulte Android DEV APK no Build and Validate da PR para a compilação em runner com SDK.
