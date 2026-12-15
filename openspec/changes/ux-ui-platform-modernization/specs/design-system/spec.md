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


### Requirement: Precision Fintech e galeria DEV
O app MUST aplicar superfícies sóbrias, geometria moderada, densidade confortável padrão e microinterações sutis, respeitando preferências existentes e movimento reduzido. A biblioteca MUST oferecer galeria de componentes exclusiva DEV com dados fictícios; builds públicos MUST NOT expor a galeria.
#### Scenario: Nova instalação
- GIVEN ausência de preferência de densidade
- WHEN o app abre
- THEN a densidade confortável é aplicada.
#### Scenario: Galeria
- GIVEN build público
- WHEN o usuário navega ou tenta acessar a galeria
- THEN a galeria não está disponível.
#### Scenario: Movimento reduzido
- GIVEN preferência de movimento reduzido
- WHEN um controle ou painel muda de estado
- THEN animações não essenciais são reduzidas ou suprimidas.

### Requirement: Contrato visual HFD-02
A implementação do dashboard MUST seguir a referência references/hfd-02.md, com tokens de espaçamento e tipografia, iconografia Lucide oficial validada, alinhamento e reflow acessível; MUST NOT sobrepor títulos, controles ou valores.
#### Scenario: Espaço reduzido
- GIVEN dashboard com texto ampliado ou largura reduzida
- WHEN cards e controles são renderizados
- THEN conteúdo reflui sem sobreposição ou perda de informação, preservando alvos de toque e máscara.

### Requirement: Contraste semântico por tema
Títulos, subtítulos, textos, ícones e estados MUST consumir tokens de foreground adequados à superfície e tema efetivo; MUST NOT herdar branco fixo em superfície clara com contraste insuficiente. Validar WCAG 2.2 AA (4,5:1 texto normal, 3:1 texto grande e componentes aplicáveis), inclusive overlays e estados interativos.
#### Scenario: Alternância de tema
- GIVEN Carteira ou Inteligência em tema escuro
- WHEN usuário alterna para claro ou sistema resolve brilho claro
- THEN títulos e textos usam foreground apropriado, permanecem legíveis e não exibem branco indevido.

### Requirement: Identidade visual dos instrumentos
O app MUST apresentar logo correto do emissor ou instrumento junto ao ticker nas listas, cards, detalhes e eventos aplicáveis, usando catálogo local offline e fallback neutro quando não houver identidade confiável. MUST NOT substituir ticker pelo logo, atribuir marca incorreta ou transmitir composição da carteira a serviço de logos. Preservar máscara e acessibilidade.
#### Scenario: Logo disponível
- GIVEN instrumento com mapeamento local válido
- WHEN renderizado em tema claro ou escuro, inclusive offline
- THEN logo e ticker aparecem legíveis e consistentes.
#### Scenario: Logo ausente ou ambíguo
- GIVEN instrumento sem mapeamento confiável ou asset inválido
- WHEN renderizado
- THEN fallback neutro e ticker legível sem falha ou consulta remota.
