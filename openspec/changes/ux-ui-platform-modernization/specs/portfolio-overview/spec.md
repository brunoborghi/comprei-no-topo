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

### Requirement: Catálogo e presets
O dashboard MUST disponibilizar os 11 widgets aprovados (Patrimônio, Rentabilidade, Proventos, Evolução patrimonial, Alocação por classe, Comparativo de benchmarks, Metas de alocação, Principais posições, Próximos eventos, Concentração, Notícias), três presets nativos Executivo, Renda Passiva e Analítico e múltiplos layouts personalizados locais. MUST NOT fabricar dados ausentes.
#### Scenario: Layouts independentes
- GIVEN dois layouts personalizados salvos
- WHEN o usuário edita e salva um deles e reinicia o app
- THEN o layout alterado permanece e o outro não é modificado.
#### Scenario: Dados indisponíveis
- GIVEN um widget sem histórico ou dados suficientes
- WHEN o widget é exibido
- THEN apresenta estado indisponível explicativo, sem série inventada.
### Requirement: Edição transacional
O dashboard MUST permitir adicionar/remover widgets, reordenar por drag and drop e controles acessíveis, expandir/reduzir e restaurar padrão; MUST manter rascunho separado até Salvar e descartar alterações ao Cancelar.
#### Scenario: Cancelar edição
- GIVEN layout salvo e alterações de ordem, tamanho ou visibilidade no rascunho
- WHEN o usuário cancela
- THEN o layout salvo permanece inalterado, inclusive após reiniciar.
#### Scenario: Salvar edição
- GIVEN alterações válidas no rascunho
- WHEN o usuário salva e reinicia
- THEN ordem, tamanho e visibilidade salvos são restaurados.
### Requirement: Persistência da máscara e exportação
O app MUST persistir a última preferência de máscara localmente e aplicá-la antes de exibir valores financeiros; MUST exigir confirmação explícita antes de cada exportação de valores reais com máscara ativa, sem desativar a máscara automaticamente.
#### Scenario: Reiniciar com máscara
- GIVEN máscara ativa persistida
- WHEN o app reinicia
- THEN nenhum valor financeiro é exibido antes da aplicação da máscara.
#### Scenario: Cancelar exportação
- GIVEN máscara ativa e solicitação de exportação de valores reais
- WHEN o usuário cancela a confirmação
- THEN nenhum arquivo com valores reais é gerado e a máscara permanece ativa.
#### Scenario: Confirmar exportação
- GIVEN máscara ativa e solicitação de exportação de valores reais
- WHEN o usuário confirma explicitamente a operação
- THEN a exportação ocorre localmente e a máscara permanece ativa.

### Requirement: Gestão de layouts
O app MUST permitir criar, renomear, duplicar, selecionar e excluir layouts personalizados com confirmação; MUST preservar presets nativos imutáveis e dados financeiros.
#### Scenario: Duplicar e excluir
- GIVEN layout personalizado salvo
- WHEN usuário duplica, renomeia e confirma exclusão da cópia
- THEN original e dados financeiros permanecem intactos.
### Requirement: Privacidade inicial e relatório mascarado
O app MUST iniciar com máscara ativa na ausência de preferência anterior e preservar escolhas existentes. MUST oferecer relatório visual mascarado ou exportação real com confirmação explícita quando máscara ativa; MUST NOT apresentar relatório mascarado como backup restaurável nem expor dados por geometria, texto ou metadados.
#### Scenario: Primeira instalação
- GIVEN ausência de preferência de máscara
- WHEN app abre
- THEN valores permanecem ocultos desde a primeira renderização.
#### Scenario: Exportar relatório mascarado
- GIVEN máscara ativa
- WHEN usuário escolhe relatório visual mascarado
- THEN arquivo local não revela valores financeiros e máscara permanece ativa.

### Requirement: Workspace de posições adaptativo
O app MUST apresentar tabela desktop e cards mobile, painel lateral de detalhe desktop e tela dedicada mobile; MUST preservar filtros e ordenação ao retornar e permitir personalizar colunas com persistência local.
#### Scenario: Retorno e preferências
- GIVEN filtros e colunas escolhidos
- WHEN usuário abre detalhe, retorna e reinicia
- THEN filtros e ordenação são preservados no retorno e colunas persistem após reinício.
### Requirement: Inteligência contextual
O app MUST organizar análises em Desempenho, Exposição, Estratégia e Histórico, com insights contextuais que identifiquem evidência, período, metodologia e limitações; MUST NOT fabricar histórico, confundir variação patrimonial com rentabilidade ou emitir ordens automáticas.
#### Scenario: Histórico insuficiente
- GIVEN ausência de dados comparáveis
- WHEN usuário consulta análise
- THEN app explica indisponibilidade sem inventar série ou insight.

## MODIFIED Requirements

### Requirement: Shell responsivo

A navegação MUST seguir adaptive-navigation em 600 e 1024 dp, preservar os cinco links legados, o resumo da carteira e a identidade visual aprovada. A barra lateral expandida MUST exibir nome, origem e meta da carteira conforme a preferência de privacidade.

#### Scenario: Identidade e dados da barra lateral

- **GIVEN** uma carteira demo ou local
- **WHEN** o shell apresenta a marca e o patrimônio
- **THEN** Viewports abaixo de 600 dp MUST usar a navegação inferior com Início, Carteira, Análises, Proventos e Mais, e MUST mostrar o hero no topo do Resumo. O build web MUST honrar `?tab=` de 0 a 4 na primeira carga.

A marca do shell MUST ser a variante aprovada do conceito C. O shell MUST NOT desenhar as letras CNT. O subtítulo da marca na sidebar MUST distinguir carteira demo de carteira local, com a mesma regra do hero. O resumo de patrimônio da sidebar MUST mostrar a meta configurada em `portfolio.targetPatrimony`.

#### Scenario: Layout estreito

- **GIVEN** um viewport abaixo de 600 dp
- **WHEN** a pessoa abre o app
- **THEN** a navegação inferior está visível e a sidebar não está

#### Scenario: Marca no shell largo

- **GIVEN** um viewport de pelo menos 1024 dp
- **WHEN** o shell é desenhado
- **THEN** a sidebar mostra a variante aprovada do conceito C e o nome "Comprei no Topo", e as letras CNT não aparecem na sidebar, na splash nem no hero

#### Scenario: Subtítulo na demo

- **GIVEN** `source.kind` igual a `demo`
- **WHEN** a sidebar está visível
- **THEN** o subtítulo da marca informa que os dados são demo

#### Scenario: Subtítulo na carteira local

- **GIVEN** um snapshot cuja origem não é `demo`
- **WHEN** a sidebar está visível
- **THEN** o subtítulo descreve a carteira como local ao aparelho

#### Scenario: Meta da sidebar

- **GIVEN** a máscara desativada e um `targetPatrimony` diferente de R$ 1.000.000
- **WHEN** o resumo de patrimônio da sidebar está visível
- **THEN** o texto da meta usa esse valor configurado

### Requirement: Theme

The app MUST offer system, light and dark modes from Config and the expanded sidebar. It MUST persist explicit local choices and default to system only when no preference exists.

#### Scenario: Persist theme

- **GIVEN** the user selects the light theme
- **WHEN** the app is opened again on the same browser or device
- **THEN** the light theme is still selected

### Requirement: Card de próximos eventos no Resumo

Quando visível, o card MUST respeitar a ordem do layout ativo em qualquer largura e manter acesso à agenda. Ocultar o widget MUST NOT remover Eventos da navegação.

#### Scenario: Conteúdo e acesso à agenda

- **GIVEN** qualquer quantidade de próximos eventos
- **WHEN** o Resumo apresenta o card
- **THEN** O card SHALL listar no máximo três eventos `isUpcoming` das posições ativas, o mais próximo primeiro. Cada linha SHALL mostrar a data, o ticker e o título. O card SHALL oferecer um controle "Ver agenda" que abre a tela Eventos definida na capacidade `events-calendar-and-news`. Enquanto `source.kind` é `demo` e os eventos exibidos vêm do exemplo embarcado, o card SHALL dizer que é demonstração. Se não houver evento futuro, o card SHALL usar o texto `resumo-eventos` da capacidade `design-system-and-branding`: título "Nenhum evento futuro na carteira." e segunda linha "A agenda está mais quieta que o grupo. Ver agenda continua aí." O controle "Ver agenda" SHALL permanecer. Falha de atualização SHALL NOT apagar o card se ainda existirem eventos para mostrar.

#### Scenario: Três próximos na demo

- **GIVEN** a demo com pelo menos três eventos futuros na agenda
- **WHEN** o Resumo está visível com o widget ativo
- **THEN** o card mostra três linhas, da data mais próxima para a mais distante, e identifica os dados como demonstração

#### Scenario: Nenhum evento futuro

- **GIVEN** uma carteira cujos eventos estão todos no passado
- **WHEN** o Resumo está visível com o widget ativo
- **THEN** o card mostra "Nenhum evento futuro na carteira." e "A agenda está mais quieta que o grupo. Ver agenda continua aí."
- **THEN** o controle "Ver agenda" ainda abre Eventos

#### Scenario: Posição inativa

- **GIVEN** um evento futuro de um ticker que não é posição ativa
- **WHEN** o card é montado
- **THEN** esse evento não ocupa uma das três vagas

#### Scenario: Lugar do card

- **GIVEN** o Resumo com o widget de próximos eventos ativo
- **WHEN** a página é desenhada em viewport estreita ou larga
- **THEN** o card de próximos eventos respeita a posição salva após o reflow
