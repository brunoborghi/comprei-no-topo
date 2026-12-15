# CNT-008–011 — Coordenação paralela
2026-12-15. Base main; fixar SHA comum após integração documental e gates. CNT-007 código presente, aceite metodológico e CNT-001 reconciliação pendentes; CNT-002 ADR final pendente para 008/010/011. Não liberar código antes dos gates.
| Pacote | Página exclusiva | Dependências |
|---|---|---|
|008|lib/pages/resumo.dart|002,004,005,006,007|
|009|lib/pages/carteira.dart|004,005,006,007|
|010|lib/pages/intelligence.dart|002,005,006,007|
|011|lib/pages/proventos.dart|002,004,006,007|
Ownership proposto, não prova de ausência de conflitos sem inspeção de imports. rentab.dart reservado até auditoria. Cada thread usa worktree e testes/goldens próprios. AppState, modelos, analytics, history, shell, rotas, DS, storage, privacy, assets, workflows e tasks.md somente leitura; mudanças comuns via integrador antes da onda. Verificar diff de cada PR contra base e interseção de paths; qualquer sobreposição exige revisão. Integrar 008,009,010,011 sequencialmente com CI e homologação a cada merge; sem merge automático. UX-PRIVACY-01 permanece CNT-016. Nenhum dado pessoal, sync ou deploy.
