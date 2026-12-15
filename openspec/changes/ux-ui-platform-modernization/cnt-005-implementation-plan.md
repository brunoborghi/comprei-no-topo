# CNT-005 — implementation-plan

1. Inventariar consumidores de cntWide, kCntBreakpoint, cntPagePadding, cntGutter, CntShellScope e rotas. Separar breakpoint do shell de layouts internos quando necessário para evitar regressão.
2. Implementar três níveis: <600, 600–1023, >=1024 logical pixels; seguir referências homologadas para controles de cada nível. Preservar árvore de conteúdo/estado e destino ativo durante resize.
3. Unificar contrato de destinos, preservar tab legada, view=eventos, back, deep links, NoticeRouter e segmento de eventos. Não criar novas telas; manter destinos e fluxos existentes.
4. Validar overlays, foco, teclado, toque, mouse, safe areas, scroll e escala 200%. Usar tokens CNT-003.
5. Isolar painel financeiro e coordenar Privacy Guard conforme ownership. Não implementar política paralela.
6. Testar, registrar cnt-005.md e abrir PR independente. Rollback por reversão de commits exclusivos; sem migração de dados.
