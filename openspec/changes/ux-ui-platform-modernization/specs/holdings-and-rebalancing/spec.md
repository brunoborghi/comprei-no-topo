## MODIFIED Requirements

### Requirement: Logos

O app MUST resolver o instrumento pelo mercado e ticker no catálogo local, sempre ao lado do ticker. MUST NOT atribuir marca por classe genérica nem consultar um serviço remoto de logos. Sem correspondência confiável ou com arquivo inválido, MUST mostrar fallback neutro acessível.

#### Scenario: Offline logo

- **GIVEN** a position in PETR4
- **WHEN** the row is painted with no network
- **THEN** `assets/logos/PETR4.svg` is shown inside the rounded mark
