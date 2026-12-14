## ADDED Requirements
### Requirement: Acessibilidade e regressão
A interface MUST oferecer foco visível, navegação por teclado, semântica, contraste adequado, alvos de toque e escala de texto; MUST NOT depender apenas de cor para estados financeiros. Meta WCAG 2.2 AA.
#### Scenario: Texto ampliado
- GIVEN escala de texto aumentada
- WHEN o usuário abre uma tela
- THEN controles essenciais continuam acessíveis sem corte impeditivo.
#### Scenario: Ganho e perda
- GIVEN indicadores positivos e negativos
- WHEN apresentados sem distinção de cor
- THEN sinais e rótulos permitem distingui-los.
