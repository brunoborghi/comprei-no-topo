## ADDED Requirements
### Requirement: Tema e densidade
O app MUST oferecer sistema (padrão para novas instalações), claro e escuro e densidade configurável, persistidos localmente; MUST preservar escolhas explícitas anteriores e separar cores financeiras de marca.
#### Scenario: Preferência do sistema
- GIVEN tema sistema
- WHEN o dispositivo muda de brilho
- THEN a interface e controles refletem o tema efetivo.
#### Scenario: Densidade
- GIVEN uma densidade escolhida
- WHEN o app reinicia
- THEN a escolha permanece sem reduzir acessibilidade.
