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

### Requirement: Breakpoints e destinos
O app MUST usar largura lógica <600 dp para navegação inferior, >=600 e <1024 dp para rail e >=1024 dp para sidebar recolhível. Mobile MUST oferecer Início, Carteira, Análises, Proventos e Mais; Mais MUST dar acesso a Lançamentos, Eventos e Configurações. MUST preservar links legados ?tab=0..4 e ?view=eventos e retorno Android/browser.
#### Scenario: Limites de viewport
- GIVEN a mesma tela ativa
- WHEN largura passa por 599, 600, 1023 e 1024 dp
- THEN navegação corresponde à classe e destino ativo permanece.
#### Scenario: Link legado
- GIVEN link legado válido
- WHEN aberto em qualquer classe de viewport
- THEN destino correspondente permanece acessível sem mudar seu significado.
