## ADDED Requirements

### Requirement: Renda efetiva e cobertura da matriz

O painel MUST distinguir pagamentos líquidos efetivos por data de pagamento, anúncios pendentes e estimativas. MUST preservar a série mensal legada como agregado de origem, sem duplicar itens ou afirmar que o agregado representa caixa recebido. MUST diferenciar ausência de cobertura e zero confirmado.

#### Scenario: Total inclui pendências

- GIVEN um mês com um pagamento recebido e outro pendente
- WHEN o usuário consulta a matriz de recebimentos
- THEN apenas o recebido entra na célula de renda efetiva e o pendente permanece identificável em separado.

#### Scenario: Cobertura incompleta

- GIVEN um total mensal sem detalhamento suficiente por ativo ou moeda
- WHEN o usuário investiga um ativo
- THEN a interface indica a lacuna sem inferir zero, câmbio ou distribuição entre ativos.
