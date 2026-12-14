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
