## ADDED Requirements

### Requirement: Limites dos dados de operação

A análise MUST manter compras e vendas separadas de entradas e saídas externas. MUST NOT fabricar taxas, tributos ou fluxos ausentes de um arquivo legado.

#### Scenario: Operações internas sem registro de aporte

- GIVEN apenas compras e vendas no arquivo
- WHEN o usuário consulta aportes externos
- THEN a cobertura insuficiente é informada e o saldo negociado continua separado.

### Requirement: Confirmação e isolamento das operações locais

O app MUST apresentar prévia, validar o conteúdo e exigir confirmação antes de aplicar uma importação. A substituição da carteira corrente MUST permanecer distinta da mesclagem do histórico. A confirmação de exportação real com máscara ativa MUST cobrir arquivo, cópia e fallback para clipboard.

#### Scenario: Importação cancelada

- GIVEN uma carteira salva e uma prévia de importação
- WHEN a pessoa cancela
- THEN a carteira, o histórico e as configurações existentes permanecem intactos.

#### Scenario: Cópia cancelada

- GIVEN máscara ativa e um pedido de cópia de dados reais
- WHEN a confirmação é recusada
- THEN o conteúdo não é copiado e nenhum arquivo é gerado.
