# Calendário de eventos e notícias da carteira

Delta desta capacidade. Tudo abaixo é **ADDED**. A baseline em `openspec/specs/` ainda não tem este arquivo; ele só entra lá no archive, depois da implementação aceita.

## ADDED Requirements

### Requirement: Modelos de evento e de notícia

O app SHALL representar cada evento corporativo com ticker, classe, `eventType`, título, data de calendário, origem, URL de documento opcional, `isUpcoming` e `impactTag`. O app SHALL representar cada notícia com ticker, título, resumo, origem, instante de publicação, URL, categoria e sentimento opcional. Um campo opcional ausente no JSON SHALL NOT impedir o parse. `eventType` SHALL ser um de: `fato_relevante`, `comunicado`, `resultado`, `assembleia`, `subscricao`, `desdobramento`, `grupamento`, `data_com`, `pagamento`, `outro`. JSON com `eventType` fora dessa lista SHALL ser lido como `outro`. Categoria de notícia SHALL ser uma de: `resultado`, `provento`, `societario`, `mercado`.

#### Scenario: JSON de evento sem URL

- **GIVEN** um JSON de evento com ticker, classe, tipo `pagamento`, título, data e origem, e sem `documentUrl`
- **WHEN** o app lê esse JSON
- **THEN** o evento existe, a URL fica vazia e o parse não falha

#### Scenario: Tipo desconhecido

- **GIVEN** um JSON de evento cujo `eventType` não está no conjunto fechado, e outro evento válido no mesmo lote
- **WHEN** o app lê esse JSON
- **THEN** o evento desconhecido entra como `outro` e o evento válido permanece

### Requirement: Data em America/Sao_Paulo

O app SHALL tratar `occursOn` como data de calendário em `America/Sao_Paulo`. O app SHALL calcular `isUpcoming` como verdadeiro quando `occursOn` é hoje ou um dia futuro nesse fuso. O app SHALL NOT deslocar uma data sem hora para o dia anterior por causa de UTC. `impactTag` SHALL ser derivado só do `eventType`: `alto` para `fato_relevante`, `resultado`, `assembleia`, `subscricao`, `desdobramento` e `grupamento`; `medio` para `comunicado` e `outro`; `info` para `data_com` e `pagamento`. Valor de impacto gravado no JSON SHALL NOT vencer essa regra.

#### Scenario: Data com no dia 15

- **GIVEN** um evento `data_com` com `occursOn` `2026-03-15` e o relógio em 15/03/2026 no fuso de São Paulo
- **WHEN** a agenda calcula próximos
- **THEN** esse evento é próximo e o impacto é `info`

#### Scenario: Navegador em UTC

- **GIVEN** um evento com `occursOn` `2026-03-15` e sem hora, aberto num fuso UTC
- **WHEN** a linha é desenhada
- **THEN** a data mostrada é 15/03/2026

### Requirement: Proventos locais viram eventos

O app SHALL criar um evento `data_com` para cada provento do snapshot com `exDate` preenchido e um evento `pagamento` para cada um com `payDate` preenchido, na classe e no ticker desse provento. O título SHALL incluir o `typeLabel`. A origem SHALL ser `snapshot`. Essa projeção SHALL acontecer sem rede. O app SHALL NOT alterar totais, gráfico ou lista da aba Proventos por causa dessa projeção. Dois eventos com o mesmo ticker, tipo, data e título SHALL aparecer uma vez.

#### Scenario: Cupom a receber

- **GIVEN** um provento com status "A receber", data com no futuro e data de pagamento no futuro
- **WHEN** a agenda abre sem rede
- **THEN** existem duas linhas, `data_com` e `pagamento`, ambas próximas, e o total de Proventos não muda

#### Scenario: Provento já pago

- **GIVEN** um provento com status que começa com "pago" e datas no passado
- **WHEN** o usuário filtra a agenda em próximos
- **THEN** essas linhas não entram no grupo Próximos e continuam disponíveis no recorte de passados

### Requirement: Agenda, documentos e filtros

A tela Eventos SHALL oferecer os segmentos Agenda, Documentos e Notícias. A Agenda SHALL abrir em dois grupos: Próximos (`isUpcoming`, data crescente) e Recentes (demais eventos com `occursOn` nos 14 dias anteriores, data decrescente). O usuário SHALL poder filtrar por texto de ticker, por classe, por `eventType` e pelo recorte próximos, recentes ou todos. Filtro sem resultado SHALL mostrar estado vazio. O segmento Documentos SHALL listar só eventos de origem `cvm-ipe` ou documento de demonstração, do mais novo para o mais antigo.

#### Scenario: Filtrar um ticker

- **GIVEN** eventos de PETR4 e de VALE3
- **WHEN** o usuário filtra por PETR4
- **THEN** só linhas de PETR4 permanecem e os grupos seguem a ordem de data

#### Scenario: Classe sem protocolo

- **GIVEN** a carteira com Renda Fixa, Previdência, Tesouro Direto ou Cripto
- **WHEN** o usuário filtra a agenda nessa classe
- **THEN** a tela explica que essa classe não tem documento CVM neste change, e não mostra erro de rede

### Requirement: Documentos CVM de companhia aberta

Na atualização ao vivo, o app SHALL ler o ZIP anual do IPE de companhias abertas em `dados.cvm.gov.br`, CSV separado por `;` e codificado em Latin-1, e SHALL ficar apenas com emissores cujo CNPJ está no mapa do ticker e com as categorias Fato Relevante, Comunicado ao Mercado, Dados Econômico-Financeiros, Assembleia, Aviso aos Acionistas, Calendário de Eventos Corporativos, Relatório Proventos e Documentos de Oferta de Distribuição Pública. O app SHALL gravar `documentUrl` com o `Link_Download` do CSV. Assembleia cuja categoria, tipo, espécie ou assunto contém "edital" ou "convocação" SHALL usar `Data_Referencia` como `occursOn`. Os demais documentos, inclusive ata de assembleia, SHALL usar `Data_Entrega`. O app SHALL NOT baixar o CSV de documentos eventuais de todos os fundos. O app SHALL NOT tratar informe mensal de FII como evento deste calendário. Ticker de ação BR ausente no mapa de emissores SHALL ser omitido dos documentos, com menção no status, sem falhar o lote inteiro.

#### Scenario: Edital e ata

- **GIVEN** duas linhas IPE de Assembleia do mesmo CNPJ, uma com espécie "Edital" e `Data_Referencia` futura, outra com espécie "Ata" e `Data_Entrega` no passado
- **WHEN** a atualização mapeia as datas
- **THEN** o edital fica próximo na data de referência e a ata fica na data de entrega

#### Scenario: Fato relevante de ação ativa

- **GIVEN** uma posição ativa em ação BR cujo CNPJ está no mapa, e uma linha IPE de Fato Relevante desse CNPJ com `Link_Download` em `rad.cvm.gov.br`
- **WHEN** a atualização do IPE termina
- **THEN** a agenda tem um `fato_relevante` de impacto alto, origem `cvm-ipe`, com essa URL, na data de entrega

#### Scenario: Posição de acionista no mesmo ZIP

- **GIVEN** o mesmo ZIP também contém categoria de valores mobiliários negociados e detidos
- **WHEN** a atualização filtra as linhas
- **THEN** essa categoria não vira evento

#### Scenario: FII

- **GIVEN** uma posição ativa de FII com data de pagamento no snapshot
- **WHEN** a agenda abre
- **THEN** o pagamento local aparece, e a atualização não baixa o arquivo de eventuais de fundos

### Requirement: Notícias só da carteira ativa

O app SHALL buscar notícias apenas para posições ativas nas classes `acoes_br`, `fiis`, `bdrs` e `stocks_eua`. O app SHALL descartar a manchete se o título e o resumo não contêm o ticker nem o nome curto do emissor. O app SHALL NOT mostrar notícia de ticker que não seja posição ativa no momento da leitura, mesmo que o cache ainda a tenha. O app SHALL NOT consultar Renda Fixa, Previdência, Tesouro Direto nem Cripto. Categoria SHALL seguir a ordem resultado, provento, societário, mercado, pelas palavras definidas no desenho. Sentimento de item vindo de RSS SHALL ficar vazio. A primeira atualização SHALL cobrir no máximo oito tickers elegíveis, os de maior valor em reais, e SHALL oferecer um controle para buscar os demais, com no máximo três pedidos em paralelo.

#### Scenario: Manchete de quem saiu da carteira

- **GIVEN** uma notícia em cache de um ticker cuja quantidade chegou a zero
- **WHEN** o feed é desenhado
- **THEN** essa notícia não aparece

#### Scenario: Resultado genérico de mercado

- **GIVEN** um item de RSS pedido para PETR4 cujo título e resumo não citam PETR4 nem o nome curto do emissor
- **WHEN** o app filtra o lote
- **THEN** o item é descartado

#### Scenario: Oito maiores

- **GIVEN** mais de oito posições elegíveis
- **WHEN** o usuário atualiza as notícias
- **THEN** só os oito de maior valor em reais são pedidos, até ele acionar a busca do restante

### Requirement: Demo, cache e snapshot intactos

Enquanto `source.kind` é `demo` e o cache do feed está vazio, o app SHALL mostrar eventos e notícias de exemplo embarcados e SHALL dizer que são demonstração. Esses exemplos SHALL usar apenas tickers da demo e SHALL NOT ser descritos como export de terminal pago. Eventos e notícias SHALL NOT entrar em `Snapshot.toJson()`. Importar um snapshot ou restaurar a demo SHALL apagar o cache do feed. Cache de feed ilegível SHALL ser descartado sem impedir a abertura da carteira.

#### Scenario: Primeira abertura da demo, sem rede

- **GIVEN** a demo embarcada, sem cache de feed e sem rede
- **WHEN** o usuário abre Eventos
- **THEN** a agenda e as notícias de exemplo aparecem rotuladas como demonstração, e os proventos locais também aparecem na agenda

#### Scenario: Importação

- **GIVEN** cache de feed preenchido com a demo
- **WHEN** o usuário importa um snapshot que não é demo
- **THEN** o cache do feed é apagado, a agenda mostra os proventos desse snapshot, e o JSON exportado não contém eventos nem notícias

#### Scenario: Round-trip do snapshot

- **GIVEN** um snapshot que o app já exibe
- **WHEN** ele passa por `toJson` e `fromJson`
- **THEN** contagens de posições, lançamentos e proventos permanecem as mesmas de antes deste change

### Requirement: Atualização explícita, CORS e falha

Buscar CVM ou RSS SHALL ser um gesto explícito. Abrir o app SHALL NOT disparar essa busca. No Android, o app SHALL conseguir pedir o ZIP do IPE e o RSS direto, com user-agent de navegador. Na Web, quando o navegador bloquear a origem, o app SHALL manter demo ou cache e SHALL explicar que a Web não alcança a CVM nem o RSS e que o Android alcança. Falha no meio de um lote SHALL preservar o cache anterior. Uma atualização bem-sucedida de uma origem SHALL substituir só o lote daquela origem e SHALL manter os eventos de origem `snapshot`. A URL de proxy SHALL estar vazia por padrão, e com URL vazia o app SHALL NOT enviar ticker nem CNPJ a um intermediário.

#### Scenario: Web bloqueada

- **GIVEN** a build Web e um navegador que bloqueia o pedido à CVM ou ao RSS
- **WHEN** o usuário atualiza
- **THEN** os eventos já visíveis permanecem e o status explica o bloqueio

#### Scenario: Android com IPE

- **GIVEN** o app Android e o ZIP do ano corrente alcançável
- **WHEN** o usuário atualiza os documentos
- **THEN** eventos `cvm-ipe` das ações BR mapeadas substituem o lote anterior de documentos, e os pagamentos projetados do snapshot continuam

#### Scenario: Rede cai depois de um cache bom

- **GIVEN** um cache de notícias com hora de busca
- **WHEN** uma nova busca falha
- **THEN** a lista anterior permanece e o status informa a falha

### Requirement: Abrir documento e notícia

Quando o evento tem `documentUrl`, o toque SHALL abrir essa URL fora do app. Quando a URL está vazia, o toque SHALL NOT fingir um documento. O toque numa notícia SHALL abrir a URL do item fora do app.

#### Scenario: Fato relevante com link

- **GIVEN** um evento `cvm-ipe` com `documentUrl` em `rad.cvm.gov.br`
- **WHEN** o usuário toca a linha
- **THEN** o sistema abre essa URL

#### Scenario: Data com local

- **GIVEN** um evento `data_com` de origem `snapshot` sem URL
- **WHEN** o usuário toca a linha
- **THEN** nenhum navegador é aberto

### Requirement: Shell desktop e celular

Em viewport de pelo menos 900px, o sidebar de 240px SHALL listar Eventos além de Resumo, Carteira, Proventos, Lançamentos e Config, com o mesmo tratamento visual de item ativo. Em viewport abaixo de 900px, a barra inferior SHALL ter exatamente os cinco destinos Resumo, Carteira, Proventos, Lançamentos e Config. Eventos no celular SHALL abrir como rota com voltar, por cima do shell, a partir do card do Resumo, e o índice selecionado da barra SHALL permanecer entre 0 e 4. A Web SHALL continuar honrando `?tab=` de 0 a 4 com o mesmo destino de hoje. `?view=eventos` SHALL abrir Eventos na primeira carga sem mudar o significado de `?tab=`.

#### Scenario: Celular

- **GIVEN** um viewport abaixo de 900px
- **WHEN** o usuário abre o app
- **THEN** a barra mostra cinco destinos e não mostra Eventos como sexto item

#### Scenario: Atalho do Resumo no celular

- **GIVEN** um viewport abaixo de 900px na aba Resumo
- **WHEN** o usuário abre Ver agenda
- **THEN** Eventos cobre a tela e voltar retorna ao Resumo com a barra ainda nos cinco destinos

#### Scenario: Desktop

- **GIVEN** um viewport de pelo menos 900px
- **WHEN** o usuário escolhe Eventos no sidebar
- **THEN** a área principal mostra Agenda, Documentos e Notícias, e o item Eventos fica ativo no sidebar

#### Scenario: Link antigo de aba

- **GIVEN** a build Web aberta com `?tab=2`
- **WHEN** a primeira carga termina
- **THEN** Proventos está visível, como antes deste change

#### Scenario: Link direto da agenda

- **GIVEN** a build Web aberta com `?view=eventos` e sem `?tab=`
- **WHEN** a primeira carga termina
- **THEN** Eventos está visível e `?tab=0` continua significando Resumo quando usado sozinho
