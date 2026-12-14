## ADDED Requirements
### Requirement: Dashboard personalizável
O app MUST permitir personalizar widgets do dashboard e persistir preferências localmente; MUST NOT fabricar histórico ou alterar cálculos.
#### Scenario: Personalização
- GIVEN configuração de widgets escolhida
- WHEN o app reinicia
- THEN a configuração permanece.
### Requirement: Privacidade visual
O app MUST oferecer controle global de ocultação de valores financeiros em telas, gráficos e semântica, sem alterar dados subjacentes.
#### Scenario: Máscara ativa
- GIVEN máscara ativa
- WHEN o usuário navega entre telas
- THEN valores financeiros permanecem ocultos, inclusive tooltips e leitura assistiva.

### Requirement: Catálogo e presets
O dashboard MUST disponibilizar os 11 widgets aprovados (Patrimônio, Rentabilidade, Proventos, Evolução patrimonial, Alocação por classe, Comparativo de benchmarks, Metas de alocação, Principais posições, Próximos eventos, Concentração, Notícias), três presets nativos Executivo, Renda Passiva e Analítico e múltiplos layouts personalizados locais. MUST NOT fabricar dados ausentes.
#### Scenario: Layouts independentes
- GIVEN dois layouts personalizados salvos
- WHEN o usuário edita e salva um deles e reinicia o app
- THEN o layout alterado permanece e o outro não é modificado.
#### Scenario: Dados indisponíveis
- GIVEN um widget sem histórico ou dados suficientes
- WHEN o widget é exibido
- THEN apresenta estado indisponível explicativo, sem série inventada.
### Requirement: Edição transacional
O dashboard MUST permitir adicionar/remover widgets, reordenar por drag and drop e controles acessíveis, expandir/reduzir e restaurar padrão; MUST manter rascunho separado até Salvar e descartar alterações ao Cancelar.
#### Scenario: Cancelar edição
- GIVEN layout salvo e alterações de ordem, tamanho ou visibilidade no rascunho
- WHEN o usuário cancela
- THEN o layout salvo permanece inalterado, inclusive após reiniciar.
#### Scenario: Salvar edição
- GIVEN alterações válidas no rascunho
- WHEN o usuário salva e reinicia
- THEN ordem, tamanho e visibilidade salvos são restaurados.
### Requirement: Persistência da máscara e exportação
O app MUST persistir a última preferência de máscara localmente e aplicá-la antes de exibir valores financeiros; MUST exigir confirmação explícita antes de cada exportação de valores reais com máscara ativa, sem desativar a máscara automaticamente.
#### Scenario: Reiniciar com máscara
- GIVEN máscara ativa persistida
- WHEN o app reinicia
- THEN nenhum valor financeiro é exibido antes da aplicação da máscara.
#### Scenario: Cancelar exportação
- GIVEN máscara ativa e solicitação de exportação de valores reais
- WHEN o usuário cancela a confirmação
- THEN nenhum arquivo com valores reais é gerado e a máscara permanece ativa.
#### Scenario: Confirmar exportação
- GIVEN máscara ativa e solicitação de exportação de valores reais
- WHEN o usuário confirma explicitamente a operação
- THEN a exportação ocorre localmente e a máscara permanece ativa.

### Requirement: Gestão de layouts
O app MUST permitir criar, renomear, duplicar, selecionar e excluir layouts personalizados com confirmação; MUST preservar presets nativos imutáveis e dados financeiros.
#### Scenario: Duplicar e excluir
- GIVEN layout personalizado salvo
- WHEN usuário duplica, renomeia e confirma exclusão da cópia
- THEN original e dados financeiros permanecem intactos.
### Requirement: Privacidade inicial e relatório mascarado
O app MUST iniciar com máscara ativa na ausência de preferência anterior e preservar escolhas existentes. MUST oferecer relatório visual mascarado ou exportação real com confirmação explícita quando máscara ativa; MUST NOT apresentar relatório mascarado como backup restaurável nem expor dados por geometria, texto ou metadados.
#### Scenario: Primeira instalação
- GIVEN ausência de preferência de máscara
- WHEN app abre
- THEN valores permanecem ocultos desde a primeira renderização.
#### Scenario: Exportar relatório mascarado
- GIVEN máscara ativa
- WHEN usuário escolhe relatório visual mascarado
- THEN arquivo local não revela valores financeiros e máscara permanece ativa.

### Requirement: Workspace de posições adaptativo
O app MUST apresentar tabela desktop e cards mobile, painel lateral de detalhe desktop e tela dedicada mobile; MUST preservar filtros e ordenação ao retornar e permitir personalizar colunas com persistência local.
#### Scenario: Retorno e preferências
- GIVEN filtros e colunas escolhidos
- WHEN usuário abre detalhe, retorna e reinicia
- THEN filtros e ordenação são preservados no retorno e colunas persistem após reinício.
### Requirement: Inteligência contextual
O app MUST organizar análises em Desempenho, Exposição, Estratégia e Histórico, com insights contextuais que identifiquem evidência, período, metodologia e limitações; MUST NOT fabricar histórico, confundir variação patrimonial com rentabilidade ou emitir ordens automáticas.
#### Scenario: Histórico insuficiente
- GIVEN ausência de dados comparáveis
- WHEN usuário consulta análise
- THEN app explica indisponibilidade sem inventar série ou insight.
