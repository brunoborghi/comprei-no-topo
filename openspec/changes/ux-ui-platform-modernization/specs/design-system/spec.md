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

### Requirement: Iconografia e homologação visual
O app MUST adotar iconografia Lucide após validação técnica e de licença, com consistência visual e rótulos acessíveis. A implementação de cada tela MUST aguardar aprovação explícita de seu design de alta fidelidade; protótipos conceituais MUST NOT ser tratados como especificações pixel-perfect.
#### Scenario: Design não aprovado
- GIVEN apenas protótipo conceitual ou design de alta fidelidade sem aprovação
- WHEN implementação da respectiva tela é planejada
- THEN implementação permanece bloqueada até aprovação registrada.
#### Scenario: Design QA
- GIVEN tela implementada com referência aprovada
- WHEN homologação visual é executada
- THEN divergências são registradas e revisadas antes da entrega.

### Requirement: Iconografia e homologação visual
O app MUST adotar iconografia Lucide após validação técnica e de licença, com consistência visual e rótulos acessíveis. A implementação de cada tela MUST aguardar aprovação explícita de seu design de alta fidelidade; protótipos conceituais MUST NOT ser tratados como especificações pixel-perfect.
#### Scenario: Design não aprovado
- GIVEN apenas protótipo conceitual ou design de alta fidelidade sem aprovação
- WHEN implementação da respectiva tela é planejada
- THEN implementação permanece bloqueada até aprovação registrada.
#### Scenario: Design QA
- GIVEN tela implementada com referência aprovada
- WHEN homologação visual é executada
- THEN divergências são registradas e revisadas antes da entrega.
