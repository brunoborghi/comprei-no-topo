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

### Requirement: Personalização acessível
O dashboard MUST oferecer controles de reordenação e tamanho equivalentes ao drag and drop, operáveis por teclado e tecnologias assistivas, com rótulos e feedback de posição.
#### Scenario: Editar sem arrastar
- GIVEN usuário em modo edição usando teclado ou leitor de tela
- WHEN utiliza controles de mover e redimensionar e salva
- THEN obtém configuração equivalente à edição por arraste, sem depender de gesto.

### Requirement: Controles contextuais acessíveis
Botões de ícone MUST ter nome acessível, foco visível e identificação contextual; ações financeiras ou destrutivas MUST ter identificação explícita. Menus e overlays MUST permitir fechamento e retorno de foco; transições MUST respeitar preferência de movimento reduzido.
#### Scenario: Ação utilitária
- GIVEN controle de privacidade representado por ícone
- WHEN usuário navega por teclado ou leitor de tela
- THEN identifica ação e estado e consegue acioná-la.
