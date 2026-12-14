## ADDED Requirements
### Requirement: Avaliação de gráficos
A implementação MUST avaliar fl_chart e alternativas com evidências de compatibilidade, licença, acessibilidade, desempenho, interação e manutenção; MUST NOT trocar biblioteca sem ADR aprovado nem fabricar séries.
#### Scenario: Escolha pendente
- GIVEN avaliação não aprovada
- WHEN a modernização começa
- THEN a biblioteca existente permanece.

### Requirement: Motor inicial e POC
O CNT Charting Engine MUST manter FL Chart como motor inicial e avaliar FL Chart e Graphic com dados sintéticos em Web e Android DEV; MUST NOT substituir dependência sem ADR final aprovado e evidências documentadas.
#### Scenario: POC inconclusiva
- GIVEN resultados insuficientes ou licença não validada
- WHEN a seleção é revisada
- THEN a biblioteca atual permanece e lacunas são registradas.
### Requirement: Componentes e catálogo progressivo
O app MUST separar modelos, tema e adapter de renderização dos cálculos financeiros; MUST implementar P0 (linha, área, donut, barras, sparkline) antes de P1 (barras agrupadas/divergentes, área empilhada) e avaliar P2 (waterfall, treemap, heatmap, candlestick OHLC) conforme dados e capacidade.
#### Scenario: Dados ausentes
- GIVEN histórico ou OHLC insuficiente
- WHEN um gráfico é solicitado
- THEN apresenta indisponibilidade explicativa sem fabricar observações.
### Requirement: Interação avançada e acessibilidade
O engine MUST suportar zoom, pan, crosshair, tooltip e seleção de séries onde aplicáveis, com alternativas acessíveis por teclado e toque, resumo textual e tabela alternativa.
#### Scenario: Seleção acessível
- GIVEN gráfico interativo com dados disponíveis
- WHEN usuário navega sem gesto de arraste
- THEN consegue consultar valores equivalentes por controles acessíveis.
### Requirement: Privacidade e integridade
O engine MUST aplicar máscara antes do adapter, ocultando séries, geometria, tooltips, semântica e tabelas reveladoras; MUST preservar cálculos e registros originais, distinguir patrimônio e retorno, proventos recebidos e projetados, identificar moeda, fonte e período e comparar benchmarks em intervalos equivalentes.
#### Scenario: Máscara ativa
- GIVEN máscara ativa
- WHEN gráfico é criado ou atualizado
- THEN renderer não recebe série financeira reveladora e alternativas não expõem valores.
#### Scenario: Intervalo insuficiente
- GIVEN benchmark sem dados suficientes para o intervalo real
- WHEN comparação é solicitada
- THEN benchmark é marcado indisponível sem interpolação inventada.
