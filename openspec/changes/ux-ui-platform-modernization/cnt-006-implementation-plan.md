# CNT-006 — implementation-plan

1. Inventariar superfícies de apresentação, charts, semântica, logs, clipboard, PDF, CSV/ZIP, JSON e backups; identificar proteções existentes. Definir classificação e política conforme specs.
2. Centralizar Privacy Guard, preferência persistente e migração segura. Máscara inicialmente ativa conforme decisão aprovada; validar comportamento de instalações existentes contra spec. Fail closed durante carga/erro; não alterar cálculos nem snapshot.
3. Aplicar política antes de construir widgets, semântica e séries; ocultar geometria, escala, tooltip, cor/indicador que revele valor quando protegido. Não gerar séries financeiras fictícias. Contrato de apresentação para CNT-005 e CNT-007; motor Dart continua puro e recebe dados reais.
4. Exportações mascaradas por padrão quando política ativa; autorização explícita por operação real antes de gerar bytes ou copiar. Cancelamento sem side effects. Backup restaurável íntegro e claramente distinto de relatório mascarado; preservar restore, histórico e formatos existentes. Inspecionar bytes, metadados, nomes e logs.
5. Coordenar shell com CNT-005; não editar arquivos exclusivos dele simultaneamente. Cobrir superfícies atuais dentro do escopo, sem redesign de telas.
6. Testar, documentar cnt-006.md, matriz de vazamentos e contrato CNT-007, abrir PR. Rollback preserva dados e compatibilidade de settings; não reexpor dados silenciosamente.
