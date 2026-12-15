# CNT-008–011 — Coordenação paralela
2026-12-15. Base main; fixar SHA comum após integração documental e gates. CNT-007 e CNT-001 aceitos com ressalvas; FL Chart aprovado. Aguardar CI e merge documental.
| Pacote | Página exclusiva | Dependências |
|---|---|---|
|008|lib/pages/resumo.dart|002,004,005,006,007|
|009|lib/pages/carteira.dart|004,005,006,007|
|010|lib/pages/intelligence.dart|002,005,006,007|
|011|lib/pages/proventos.dart|002,004,006,007|
Ownership proposto, não prova de ausência de conflitos sem inspeção de imports. rentab.dart reservado até auditoria. Cada thread usa worktree e testes/goldens próprios. AppState, modelos, analytics, history, shell, rotas, DS, storage, privacy, assets, workflows e tasks.md somente leitura; mudanças comuns via integrador antes da onda. Verificar diff de cada PR contra base e interseção de paths; qualquer sobreposição exige revisão. Integrar 008,009,010,011 sequencialmente com CI e homologação a cada merge; sem merge automático. UX-PRIVACY-01 permanece CNT-016. Nenhum dado pessoal, sync ou deploy.


## Homologação do mantenedor — 2026-12-15
CNT-001: reconciliação técnica aceita com ressalvas; CI integrada e builds Android comprovados, homologação visual em aparelho permanece gate de entrega. CNT-002: FL Chart aprovado como motor definitivo desta onda, sem troca de dependência; Android GPU real, TalkBack, retenção prolongada e tamanho/licenças de distribuição permanecem validações de entrega, não evidências concluídas. CNT-007: metodologia v1 de cnt-007.md aprovada integralmente, incluindo universo, janelas, deduplicação, FX, cobertura, precisão e N/D; sem aprovação de fórmulas futuras ou dados insuficientes. Ownership paralelo aprovado: preservar interfaces públicas de intelligence.dart consumidas por resumo.dart; rentab.dart reservado ao integrador. PR #19 autorizada somente após CI e revisão aprovadas. Fixar SHA comum após merge; sem deploy. Nenhum gate de teste pode ser marcado aprovado sem evidência.
