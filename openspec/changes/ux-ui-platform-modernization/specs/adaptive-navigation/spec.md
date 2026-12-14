## ADDED Requirements
### Requirement: Navegação adaptativa
O app MUST adaptar navegação a viewport compacto, intermediário e expandido, preservando acesso às capacidades, estado, voltar e links existentes.
#### Scenario: Resize
- GIVEN uma tela aberta
- WHEN a viewport muda de categoria
- THEN a mesma tela permanece acessível e selecionada.

### Requirement: Layout compartilhado responsivo
O dashboard MUST usar uma configuração lógica compartilhada entre tamanhos de viewport no mesmo dispositivo, adaptando colunas e largura sem perder ordem, visibilidade ou intenção de tamanho; MUST NOT sincronizar preferências entre dispositivos.
#### Scenario: Reflow
- GIVEN layout personalizado salvo
- WHEN o usuário redimensiona a janela ou muda orientação
- THEN os widgets se reorganizam para a viewport e a configuração lógica salva não é alterada.
