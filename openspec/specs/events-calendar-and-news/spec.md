# Calendário de eventos e notícias da carteira

## Purpose

Agenda da carteira, documentos públicos da CVM e notícias dos tickers ativos. O cache do feed fica fora do snapshot.

## Requirements

### Requirement: Modelos de evento e de notícia

O app SHALL representar cada evento corporativo com ticker, classe, `eventType`, título, data de calendário, origem, URL de documento opcional, `isUpcoming` e `impactTag`.

#### Scenario: Normalização de entradas

- **GIVEN** um lote de eventos e notícias
- **WHEN** o app interpreta campos opcionais e categorias
- **THEN** O app SHALL representar cada notícia com ticker, título, resumo, origem, instante de publicação, URL, categoria e sentimento opcional. Um campo opcional ausente no JSON SHALL NOT impedir o parse. `eventType` SHALL ser um de: `fato_relevante`, `comunicado`, `resultado`, `assembleia`, `subscricao`, `desdobramento`, `grupamento`, `data_com`, `pagamento`, `relatorio_gerencial`, `informe_mensal`, `outro`. JSON com `eventType` fora dessa lista SHALL ser lido como `outro`. Categoria de notícia SHALL ser uma de: `resultado`, `provento`, `societario`, `mercado`.

#### Scenario: JSON de evento sem URL

- **GIVEN** um JSON de evento com ticker, classe, tipo `informe_mensal`, título, data e origem, e sem `documentUrl`
- **WHEN** o app lê esse JSON
- **THEN** o evento existe, a URL fica vazia e o parse não falha

#### Scenario: Tipo desconhecido

- **GIVEN** um JSON de evento cujo `eventType` não está no conjunto fechado, e outro evento válido no mesmo lote
- **WHEN** o app lê esse JSON
- **THEN** o evento desconhecido entra como `outro` e o evento válido permanece

### Requirement: Data em America/Sao_Paulo

O app SHALL tratar `occursOn` como data de calendário em `America/Sao_Paulo`.

#### Scenario: Classificação do impacto

- **GIVEN** um evento com data de calendário
- **WHEN** a agenda calcula o impacto
- **THEN** O app SHALL calcular `isUpcoming` como verdadeiro quando `occursOn` é hoje ou um dia futuro nesse fuso. O app SHALL NOT deslocar uma data sem hora para o dia anterior por causa de UTC. `impactTag` SHALL ser derivado só do `eventType`: `alto` para `fato_relevante`, `resultado`, `assembleia`, `subscricao`, `desdobramento` e `grupamento`; `medio` para `comunicado`, `relatorio_gerencial` e `outro`; `info` para `data_com`, `pagamento` e `informe_mensal`. Valor de impacto gravado no JSON SHALL NOT vencer essa regra.

#### Scenario: Data com no dia 15

- **GIVEN** um evento `data_com` com `occursOn` `2026-03-15` e o relógio em 15/03/2026 no fuso de São Paulo
- **WHEN** a agenda calcula próximos
- **THEN** esse evento é próximo e o impacto é `info`

#### Scenario: Navegador em UTC

- **GIVEN** um evento com `occursOn` `2026-03-15` e sem hora, aberto num fuso UTC
- **WHEN** a linha é desenhada
- **THEN** a data mostrada é 15/03/2026

#### Scenario: Relatório não é fato

- **GIVEN** um evento `relatorio_gerencial` e um evento `informe_mensal`
- **WHEN** o impacto é calculado
- **THEN** o relatório é `medio` e o informe é `info`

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

A tela Eventos SHALL oferecer os segmentos Agenda, Documentos e Notícias.

#### Scenario: Recorte documental

- **GIVEN** uma agenda filtrada
- **WHEN** a pessoa abre Documentos
- **THEN** A Agenda SHALL abrir em dois grupos: Próximos (`isUpcoming`, data crescente) e Recentes (demais eventos com `occursOn` nos 14 dias anteriores, data decrescente). O usuário SHALL poder filtrar por texto de ticker, por classe, por `eventType` e pelo recorte próximos, recentes ou todos. Filtro sem resultado SHALL mostrar estado vazio. O segmento Documentos SHALL listar só eventos de origem `cvm-ipe`, `cvm-fii`, `cvm-fii-informe` ou documento de demonstração, do mais novo para o mais antigo.

#### Scenario: Filtrar um ticker

- **GIVEN** eventos de PETR4 e de um FII ativo
- **WHEN** o usuário filtra pelo ticker do FII
- **THEN** só linhas desse ticker permanecem e os grupos seguem a ordem de data

#### Scenario: Classe sem protocolo

- **GIVEN** a carteira com Renda Fixa, Previdência, Tesouro Direto ou Cripto
- **WHEN** o usuário filtra a agenda nessa classe
- **THEN** a tela explica que essa classe não tem documento CVM, e não mostra erro de rede

#### Scenario: FII não usa a frase de classe sem protocolo

- **GIVEN** uma posição ativa de FII e um documento `cvm-fii` desse ticker
- **WHEN** o usuário filtra a agenda na classe FIIs
- **THEN** a linha do documento aparece, e a frase de classe sem protocolo não aparece

### Requirement: Documentos CVM de companhia aberta

O app SHALL filtrar localmente documentos IPE por emissor e categoria e preservar a data e o endereço de origem.

#### Scenario: Seleção de documentos e datas

- **GIVEN** o arquivo anual de companhias
- **WHEN** o importador associa documentos aos emissores
- **THEN** Na atualização ao vivo de ações, o app SHALL ler o ZIP anual do IPE de companhias abertas em `dados.cvm.gov.br`, CSV separado por `;` e codificado em Latin-1, e SHALL ficar apenas com emissores cujo CNPJ está no mapa do ticker e com as categorias Fato Relevante, Comunicado ao Mercado, Dados Econômico-Financeiros, Assembleia, Aviso aos Acionistas, Calendário de Eventos Corporativos, Relatório Proventos e Documentos de Oferta de Distribuição Pública. O app SHALL gravar `documentUrl` com o `Link_Download` do CSV. Assembleia cuja categoria, tipo, espécie ou assunto contém "edital" ou "convocação" SHALL usar `Data_Referencia` como `occursOn`. Os demais documentos, inclusive ata de assembleia, SHALL usar `Data_Entrega`. Documento de FII SHALL seguir o requisito "Documentos CVM de FII", e não este. O app SHALL NOT tratar informe mensal de FII como `fato_relevante`. Ticker de ação BR ausente no mapa de emissores SHALL ser omitido dos documentos, com menção no status, sem falhar o lote inteiro.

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

#### Scenario: Pagamento de FII continua local

- **GIVEN** uma posição ativa de FII com data de pagamento no snapshot
- **WHEN** a agenda abre sem rede
- **THEN** o pagamento local aparece, com origem `snapshot`

### Requirement: Notícias só da carteira ativa

O app SHALL buscar notícias apenas para posições ativas nas classes `acoes_br`, `fiis`, `bdrs` e `stocks_eua`.

#### Scenario: Critérios de seleção e tamanho do lote

- **GIVEN** uma carteira com várias classes
- **WHEN** a pessoa pede notícias
- **THEN** O app SHALL descartar a manchete se o título e o resumo não contêm o ticker nem o nome curto do emissor. O app SHALL NOT mostrar notícia de ticker que não seja posição ativa no momento da leitura, mesmo que o cache ainda a tenha. O app SHALL NOT consultar Renda Fixa, Previdência, Tesouro Direto nem Cripto, nem no caminho direto nem pelo Worker. Cripto permanece fora do feed: Bruno confirmou essa exclusão, e ela não depende de a URL do Worker estar preenchida. Categoria SHALL seguir a ordem resultado, provento, societário, mercado, pelas palavras definidas no desenho. Sentimento de item vindo de RSS SHALL ficar vazio. A primeira atualização SHALL cobrir no máximo oito tickers elegíveis, os de maior valor em reais, e SHALL oferecer um controle para buscar os demais, com no máximo três pedidos em paralelo. Cada pedido ao Worker SHALL levar um único ticker.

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

#### Scenario: Cripto fora, com Worker ligado

- **GIVEN** uma posição ativa em `cripto` com o maior valor da carteira, outras posições elegíveis, e a URL do Worker preenchida
- **WHEN** o usuário atualiza as notícias
- **THEN** nenhum pedido contém o ticker dessa posição de cripto, e a notícia dela não aparece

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

Buscar CVM ou RSS SHALL ser um gesto explícito do botão de atualizar.

#### Scenario: Roteamento e recuperação

- **GIVEN** uma atualização explícita do feed
- **WHEN** o app escolhe a origem e processa a resposta
- **THEN** Abrir a interface SHALL NOT disparar essa busca. Um trabalho agendado de aviso, quando existir, não substitui o botão e a abertura da interface continua sem busca. No Android, com a URL do Worker vazia, o app SHALL conseguir pedir o ZIP do IPE e o RSS direto, com user-agent de navegador. Na Web, com a URL do Worker vazia, quando o navegador bloquear a origem, o app SHALL manter demo ou cache e SHALL explicar que a Web não alcança a CVM nem o RSS e que o Android alcança. Essa frase SHALL ser literal.

O app SHALL guardar o endereço do Worker no campo opcional `workerUrl` do snapshot e o token só nas configurações locais do aparelho. Os dois SHALL estar vazios por padrão. `Snapshot.toJson()` SHALL incluir `workerUrl` quando ela estiver preenchida e SHALL NOT incluir o token. O snapshot embarcado SHALL NOT trazer `workerUrl`. Importar um snapshot SHALL aplicar a `workerUrl` do arquivo e SHALL NOT apagar o token local. Restaurar a demo SHALL limpar `workerUrl`, porque o arquivo embarcado não tem uma, e SHALL NOT apagar o token. Com a URL vazia, ou com URL preenchida e token vazio, o app SHALL NOT enviar ticker nem CNPJ a um intermediário. Falta de token com URL preenchida SHALL produzir status literal.

Com endereço e token preenchidos, a atualização SHALL pedir o ZIP do IPE do ano em `GET /v1/ipe?year=` e cada notícia em `GET /v1/news` com um único ticker. O pedido do IPE SHALL NOT incluir CNPJ, ticker nem o snapshot. O app SHALL mandar o token no header `Authorization` e SHALL NOT colocá-lo na query. O Worker SHALL buscar só `dados.cvm.gov.br`, `news.google.com`, `feeds.finance.yahoo.com`, `query1.finance.yahoo.com` e `query2.finance.yahoo.com`, SHALL recusar outro host, SHALL recusar POST e SHALL recusar um corpo de snapshot. A resposta do IPE SHALL ser o ZIP, sem parse no Worker. Uma resposta 304 SHALL manter o lote `cvm-ipe` já salvo. Cotação SHALL seguir o requisito de cotações em `benchmarks-and-charts`, pelo caminho `GET /v1/quote` com um único símbolo.

Falha no meio de um lote, resposta 401, resposta 429 ou JSON inválido SHALL preservar o cache anterior e SHALL mostrar status literal. Uma atualização bem-sucedida de uma origem SHALL substituir só o lote daquela origem e SHALL manter os eventos de origem `snapshot`. No Android, se o Worker falhar e a URL estiver preenchida, o app SHALL tentar o caminho direto. Na Web, o app SHALL NOT tentar um proxy que não seja o endereço configurado.

Na Web, com URL e token, a cotação SHALL usar este Worker, um símbolo por pedido. Sem URL, a frase de cotação bloqueada do Yahoo permanece a do requisito de cotações em `benchmarks-and-charts`.

#### Scenario: Web sem endereço

- **GIVEN** a build Web e o endereço do Worker vazio
- **WHEN** o usuário atualiza e o navegador bloqueia a CVM ou o RSS
- **THEN** os eventos já visíveis permanecem, o status explica o bloqueio em frase literal, e nenhum pedido segue para um intermediário

#### Scenario: Web com Worker

- **GIVEN** a build Web, um endereço https e um token salvos
- **WHEN** o usuário atualiza os documentos
- **THEN** o app pede `GET /v1/ipe` com o ano e sem CNPJ, e os eventos `cvm-ipe` substituem o lote anterior de documentos

#### Scenario: Token recusado

- **GIVEN** um cache de notícias já visível e um Worker que responde 401
- **WHEN** o usuário atualiza
- **THEN** a lista anterior permanece e o status é literal

#### Scenario: Android direto

- **GIVEN** o app Android, URL vazia e o ZIP do ano corrente alcançável
- **WHEN** o usuário atualiza os documentos
- **THEN** eventos `cvm-ipe` das ações BR mapeadas substituem o lote anterior de documentos, e os pagamentos projetados do snapshot continuam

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

Em viewport de pelo menos 900px, o sidebar de 240px SHALL listar Eventos além de Resumo, Carteira, Proventos, Lançamentos e Config, com o mesmo tratamento visual de item ativo.

#### Scenario: Rotas antigas

- **GIVEN** uma URL de aba ou agenda
- **WHEN** o shell interpreta o destino
- **THEN** Em viewport abaixo de 900px, a barra inferior SHALL ter exatamente os cinco destinos Resumo, Carteira, Proventos, Lançamentos e Config. Eventos no celular SHALL abrir como rota com voltar, por cima do shell, a partir do card do Resumo, e o índice selecionado da barra SHALL permanecer entre 0 e 4. A Web SHALL continuar honrando `?tab=` de 0 a 4 com o mesmo destino de hoje. `?view=eventos` SHALL abrir Eventos na primeira carga sem mudar o significado de `?tab=`.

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

### Requirement: Documentos CVM de FII

A atualização SHALL filtrar documentos e informes por fundo, tipo, competência e versão.

#### Scenario: Seleção e transporte dos dados de fundos

- **GIVEN** uma atualização com FIIs ativos
- **WHEN** o app processa os arquivos públicos
- **THEN** Para cada posição ativa em `fiis` cujo CNPJ está no mapa público de emissores, a atualização SHALL incluir evento `fato_relevante` e `relatorio_gerencial` a partir das linhas do CSV de documentos eventuais de fundos em que `TP_FUNDO_CLASSE` é `FII` e `TP_DOC` é `FATO RELEV` ou `RELAT GERENCIAL`, e evento `informe_mensal` a partir do ZIP de informe mensal de FII. `occursOn` de fato relevante e de relatório SHALL ser `DT_RECEB`, ou `DT_COMPTC` se o recebimento vier vazio. `occursOn` do informe SHALL ser a data de competência. O título do informe e do relatório SHALL citar a competência. O app SHALL guardar só a maior versão do informe para o mesmo ticker e a mesma competência. Fato relevante e relatório SHALL gravar `documentUrl` com `LINK_ARQ`. Informe SHALL ter URL vazia. Origem SHALL ser `cvm-fii` ou `cvm-fii-informe`. `AGO` SHALL virar `assembleia` com `occursOn` em `DT_RECEB` (ou `DT_COMPTC` se o recebimento vier vazio). `EDITAL AGO` SHALL virar `assembleia` com `occursOn` em `DT_COMPTC`. O impacto de `assembleia` permanece `alto`. O app SHALL NOT criar evento para os demais `TP_DOC`, inclusive regulamento, aviso ao mercado, `AGE` e demonstração anual. Ticker de FII sem CNPJ resolvido SHALL ser omitido, com menção no status, sem falhar o lote.

O app SHALL NOT enviar a lista de CNPJs nem o snapshot para obter esses documentos. Com a URL do Worker preenchida, o app SHALL baixar um extrato público já restrito aos tipos acima e SHALL filtrar os CNPJs no aparelho. Com a URL vazia, a build Web SHALL NOT baixar o CSV de eventuais de fundos nem o ZIP do informe. No Android, com a URL vazia, o CSV de eventuais SHALL ser pedido só em rede não medida, com validação condicional (`ETag` ou `Last-Modified`); resposta 304 SHALL manter o lote já salvo. Rede móvel SHALL NOT baixar esse CSV no gesto padrão, e o app SHALL oferecer um controle explícito para baixar mesmo assim. Enquanto o informe mensal não estiver incluído no extrato, o Android com a URL vazia SHALL pedir o ZIP do informe também em rede móvel. Abrir a interface SHALL NOT disparar nenhum desses pedidos. Parse de CSV SHALL ocorrer fora da isolate de UI. Falha de parse ou de rede SHALL preservar o cache anterior e os eventos de origem `snapshot`.

#### Scenario: Fato relevante de FII

- **GIVEN** uma posição ativa de FII cujo CNPJ está no mapa, e uma linha `FATO RELEV` desse CNPJ com `LINK_ARQ`
- **WHEN** a atualização de FII termina
- **THEN** a agenda tem um `fato_relevante` de impacto alto, origem `cvm-fii`, com essa URL, na data de recebimento

#### Scenario: Relatório não vira fato

- **GIVEN** uma linha `RELAT GERENCIAL` do mesmo CNPJ
- **WHEN** a atualização mapeia o tipo
- **THEN** o evento é `relatorio_gerencial` de impacto médio, e não é `fato_relevante`

#### Scenario: Informe sem PDF

- **GIVEN** duas versões de informe mensal do mesmo FII na mesma competência
- **WHEN** a atualização grava o informe
- **THEN** existe uma linha `informe_mensal`, sem URL, da versão maior, e nenhuma das duas é `fato_relevante`

#### Scenario: Edital de assembleia

- **GIVEN** uma linha `EDITAL AGO` com `DT_COMPTC` futura e `DT_RECEB` anterior, do CNPJ de um FII ativo
- **WHEN** a atualização mapeia a data
- **THEN** o evento é `assembleia` de impacto alto, na data de `DT_COMPTC`, e não é `fato_relevante`

#### Scenario: Ata de assembleia

- **GIVEN** uma linha `AGO` do mesmo fundo com `DT_RECEB` preenchido
- **WHEN** a atualização mapeia a data
- **THEN** o evento é `assembleia` na data de recebimento

#### Scenario: Regulamento no mesmo CSV

- **GIVEN** o CSV também contém `REGUL FDO` daquele CNPJ
- **WHEN** a atualização filtra as linhas
- **THEN** o regulamento não vira evento

#### Scenario: Web sem Worker

- **GIVEN** a build Web e a URL do Worker vazia
- **WHEN** o usuário atualiza
- **THEN** o app não pede o CSV de eventuais de fundos, e o cache anterior de documentos permanece

#### Scenario: Rede móvel no Android

- **GIVEN** o Android, URL do Worker vazia e rede móvel medida
- **WHEN** o usuário aperta o botão principal de atualizar
- **THEN** o CSV de eventuais de fundos não é baixado

#### Scenario: Pedido sem a carteira

- **GIVEN** a URL do Worker preenchida e dois FIIs ativos
- **WHEN** o app pede o extrato
- **THEN** a URL do pedido não contém CNPJ, ticker nem `positions`

### Requirement: Card do informe

No segmento Documentos, cada `informe_mensal` SHALL ser um card, não só uma linha.

#### Scenario: Campos e política de rede

- **GIVEN** um informe com competência conhecida
- **WHEN** o app monta o card com os dados disponíveis
- **THEN** O card SHALL mostrar a competência, o patrimônio líquido em reais, o resultado e a vacância. Os números SHALL usar figuras tabulares. O card SHALL NOT abrir navegador. A notificação desse informe, quando o resumo de documentos estiver ligado, SHALL NOT incluir patrimônio, resultado, vacância nem qualquer valor em reais.

Os campos SHALL ser estes, medidos em 13/12/2026:

- Patrimônio: `Patrimonio_Liquido` de `inf_mensal_fii_complemento_AAAA.csv`, na competência do card.
- Resultado: `Resultado_Trimestral_Liquido_Financeiro` de `inf_trimestral_fii_resultado_contabil_financeiro_AAAA.csv`, do trimestre que cobre a competência, com o rótulo do trimestre. Se o trimestral ainda não foi lido, o campo mostra "—".
- Vacância: média de `Percentual_Vacancia` em `inf_trimestral_fii_imovel_AAAA.csv` para o mesmo CNPJ e trimestre. Se não houver imóvel, o campo mostra "não se aplica".

O ZIP trimestral (cerca de 2 MB em 13/12/2026) SHALL seguir a mesma regra de rede do ZIP mensal de 1,4 MB: pode ir em rede móvel. O CSV de 39 MB continua só em Wi-Fi no gesto padrão.

#### Scenario: Card com patrimônio

- **GIVEN** um informe mensal de um FII ativo com `Patrimonio_Liquido` conhecido
- **WHEN** o segmento Documentos é desenhado
- **THEN** o card mostra esse patrimônio em reais e a competência
- **THEN** o toque não abre navegador

#### Scenario: Notificação sem os números

- **GIVEN** o mesmo informe e o interruptor de outros documentos ligado
- **WHEN** o trabalho de aviso compõe o resumo
- **THEN** o texto do aviso não contém o patrimônio nem a vacância

### Requirement: Cadastro para achar o CNPJ

Bruno confirmou o cadastro vivo, não o `cad_fi.csv`. Esse CSV, em 13/12/2026, não tem coluna de ticker e tem 7 FIIs em funcionamento. O app SHALL NOT baixá-lo para resolver ticker.

#### Scenario: Atualização do índice de emissores

- **GIVEN** um mapa embarcado e a conectividade atual
- **WHEN** o app verifica o cadastro
- **THEN** O app SHALL baixar `registro_fundo_classe.zip` de `dados.cvm.gov.br` (o cadastro vivo) e SHALL usar `assets/issuer_map.json` como índice ticker → CNPJ, estendido aos FIIs listados pelo tool, sem quantidade e sem preço. O download SHALL atualizar a situação e o CNPJ dos tickers que o mapa já tem. O app SHALL NOT atribuir CNPJ por semelhança de nome quando houver mais de um fundo candidato. Ticker ausente no mapa SHALL ficar no status.

No Android, com rede móvel, o gesto padrão SHALL NOT baixar esse ZIP, e SHALL haver um controle explícito para baixar mesmo assim. Em Wi-Fi, o pedido SHALL ser condicional. 304 SHALL manter o mapa já salvo. O app SHALL NOT baixar o cadastro ao abrir a interface, e SHALL NOT repetir o download condicional mais de uma vez a cada 7 dias, salvo o botão de atualizar. Na Web, com URL e token do Worker, o app SHALL receber o ZIP por repasse (`GET /v1/registro-fundo`), sem CNPJ na query e sem parse no Worker. Na Web sem Worker, o app SHALL NOT baixar o cadastro e SHALL usar o mapa embarcado. O parse SHALL ocorrer fora da isolate de UI. O app SHALL guardar o mapa pequeno derivado, não precisa manter o ZIP para sempre depois do parse.

#### Scenario: Nome parecido não cola CNPJ

- **GIVEN** dois fundos no cadastro cuja denominação contém "renda urbana" e um ticker que o mapa não tem
- **WHEN** a atualização tenta resolver o CNPJ
- **THEN** nenhum dos dois CNPJs é gravado nesse ticker, e o status menciona a ausência

#### Scenario: Web sem Worker usa o mapa embarcado

- **GIVEN** a build Web, URL do Worker vazia, e um FII da demo presente no `issuer_map`
- **WHEN** o usuário atualiza
- **THEN** o app não pede `cad_fi.csv` nem o ZIP de registro, e o CNPJ do mapa embarcado pode filtrar o extrato se o extrato estiver em cache

### Requirement: Aviso local no Android, sem servidor de push

No Android, o app SHALL poder agendar um trabalho periódico que poste notificação local de data com, pagamento e documento CVM com a interface fechada.

#### Scenario: Periodicidade e rede

- **GIVEN** avisos configurados
- **WHEN** o trabalho roda em segundo plano
- **THEN** O app SHALL NOT usar FCM nem outro remetente remoto, e SHALL NOT enviar ticker, CNPJ ou snapshot a um servidor para decidir o aviso. A Web SHALL NOT pedir permissão de push do navegador e SHALL explicar que o aviso é do app Android. O trabalho SHALL NOT buscar RSS de notícia.

O trabalho SHALL rodar no máximo uma vez a cada 24 horas, sem alarme exato e sem serviço em primeiro plano. Data com e pagamento SHALL ser calculados do snapshot, sem rede, em `America/Sao_Paulo`. Documento SHALL ser buscado só quando o interruptor de documentos correspondente estiver ligado. Arquivo grande SHALL obedecer à regra de rede do requisito de documentos de FII, quando esse requisito existir; até lá, o ZIP do IPE SHALL ser pedido só em rede não medida.

#### Scenario: App fechado na data com

- **GIVEN** o aviso ligado, permissão concedida, uma posição ativa com data com hoje em São Paulo, e a interface fechada
- **WHEN** o trabalho periódico roda fora do horário silencioso
- **THEN** o Android mostra uma notificação local dessa data com

#### Scenario: Sem FCM

- **GIVEN** o aviso ligado
- **WHEN** o trabalho é agendado
- **THEN** o app não registra token de aparelho e não envia a lista de tickers a um servidor

#### Scenario: Web

- **GIVEN** a build Web
- **WHEN** Config está visível
- **THEN** a seção de avisos informa que o recurso é do app Android e não pede permissão ao navegador

### Requirement: Permissão e interruptores

O interruptor-mestre SHALL nascer desligado.

#### Scenario: Preferências e silêncio

- **GIVEN** um aparelho com avisos configuráveis
- **WHEN** a pessoa ativa ou revoga os avisos
- **THEN** A primeira abertura do app SHALL NOT pedir `POST_NOTIFICATIONS`. Ao ligar o mestre no Android 13 ou mais novo, o app SHALL explicar o motivo e só então pedir a permissão. Se o usuário negar, o mestre SHALL permanecer desligado e o app SHALL mostrar uma frase literal, sem pedir de novo naquele gesto. Se a permissão for revogada depois, ao voltar ao primeiro plano o app SHALL desligar o mestre e SHALL cancelar o trabalho.

Com o mestre ligado pela primeira vez, os interruptores de data com, pagamento e fatos relevantes SHALL nascer ligados, e o de outros documentos SHALL nascer desligado. As preferências SHALL ficar nas configurações locais e SHALL NOT entrar em `Snapshot.toJson()`. Enquanto `source.kind` é `demo`, o título de cada notificação SHALL começar com "Demonstração". Config SHALL dizer que a carteira demo avisa com esse prefixo. As regras de "só hoje", de deduplicação e de não despejar o histórico SHALL valer também para a demo.

O horário silencioso padrão SHALL ser 21:00–07:00 em `America/Sao_Paulo`. Notificação que cair nessa janela SHALL esperar 07:00. Data com e pagamento SHALL continuar esperando a primeira janela depois das 08:00, que já é depois do fim do silêncio. O app SHALL NOT postar uma notificação por hora de atraso.

#### Scenario: Permissão negada

- **GIVEN** o Android 13 ou mais novo e o mestre desligado
- **WHEN** o usuário liga o mestre e nega a permissão do sistema
- **THEN** o mestre fica desligado, nenhum trabalho fica agendado, e o texto é literal

#### Scenario: Demo

- **GIVEN** a carteira demo, o mestre ligado, permissão concedida, e uma data com hoje em São Paulo
- **WHEN** o trabalho roda depois das 08:00
- **THEN** a notificação é postada e o título começa com "Demonstração"

### Requirement: Canais, texto e deduplicação

O app SHALL criar três canais: `carteira_datas` (importância default) para data com e pagamento, `cvm_fatos` (importância high) para cada `fato_relevante`, e `cvm_documentos` (importância default) para um resumo dos demais documentos novos do dia.

#### Scenario: Conteúdo e agrupamento

- **GIVEN** vários eventos elegíveis
- **WHEN** o trabalho prepara as notificações do dia
- **THEN** O resumo SHALL ser postado só com o interruptor de outros documentos ligado.

O título e o corpo SHALL NOT conter valor em reais, quantidade, preço nem percentual da carteira. A visibilidade SHALL ser privada: na tela bloqueada o texto público SHALL ser "Evento da carteira", sem ticker. O toque numa data com ou num pagamento SHALL abrir a Agenda. O toque num fato relevante ou no resumo SHALL abrir Documentos.

Data com e pagamento SHALL ser avisados só quando `occursOn` é o dia corrente em `America/Sao_Paulo`. No máximo três data com e três pagamentos SHALL virar aviso individual nesse dia, na ordem alfabética do ticker. Do quarto em diante, o restante daquele tipo SHALL virar um único aviso cujo título contém "mais N" e "hoje", em que N é a quantidade que ficou de fora dos três. Na demo, esse resumo também SHALL começar com "Demonstração". O toque nesse resumo SHALL abrir a Agenda. Documento SHALL ser avisado só se a data de entrega ou de recebimento está nos últimos 3 dias. A primeira execução com o aviso ligado SHALL marcar o histórico anterior como já visto e SHALL NOT despejar o ano inteiro. A mesma chave (ticker, tipo, data e URL ou título) SHALL NOT gerar um segundo aviso. Importar um snapshot ou restaurar a demo SHALL apagar essas chaves e SHALL NOT apagar os interruptores.

#### Scenario: Sem valor na notificação

- **GIVEN** um provento local cujo título de agenda inclui o valor líquido
- **WHEN** a notificação de pagamento é composta
- **THEN** o texto não contém "R$" nem o valor

#### Scenario: Fato relevante uma vez

- **GIVEN** um fato relevante já avisado
- **WHEN** o trabalho roda de novo
- **THEN** esse fato não gera outra notificação

#### Scenario: Dezesseis pagamentos no mesmo dia

- **GIVEN** a carteira demo com 16 pagamentos cuja data é hoje em São Paulo, e o aviso de pagamento ligado
- **WHEN** o trabalho posta os avisos depois das 08:00
- **THEN** existem três notificações individuais de pagamento, com prefixo "Demonstração"
- **THEN** existe uma quarta notificação cujo título contém "Demonstração", "mais 13" e "hoje"
- **THEN** não existem 16 notificações de pagamento

#### Scenario: Outros documentos em resumo

- **GIVEN** três relatórios novos na janela de 3 dias e o interruptor de outros documentos ligado
- **WHEN** o trabalho posta avisos
- **THEN** existe uma notificação de resumo, e não três notificações de relatório

#### Scenario: Importação limpa o já avisado

- **GIVEN** chaves de aviso gravadas
- **WHEN** o usuário importa um snapshot
- **THEN** as chaves são apagadas e os interruptores permanecem como estavam

### Requirement: Textos de estado vazio da agenda

Quando a Agenda, Documentos ou Notícias não têm linha para mostrar, o app SHALL usar o texto e o botão da tabela de estado vazio em `design-system-and-branding`, no id correspondente.

#### Scenario: Mensagens por segmento

- **GIVEN** um segmento sem resultados
- **WHEN** a pessoa examina o vazio e suas ações
- **THEN** A frase de que a classe não tem documento CVM SHALL ser o id `classe-sem-protocolo`, para Renda Fixa, Previdência, Tesouro Direto e Cripto. O botão "Ver outras classes" SHALL limpar o filtro de classe. FII SHALL NOT usar esse id quando houver documento de FII para mostrar; na ausência de documento, FII SHALL usar `docs-cache` ou `docs-demo`, conforme a carteira. O botão "Atualizar documentos" e o botão "Buscar notícias" SHALL disparar a atualização já existente. A falha dessa atualização SHALL permanecer no status literal, fora do texto do vazio.

#### Scenario: Filtro da agenda

- **GIVEN** eventos na carteira e um filtro que não deixa nenhum
- **WHEN** a Agenda é desenhada
- **THEN** o título é "Nenhum evento com esse filtro."
- **THEN** a segunda linha diz que o recorte ficou exigente e que as datas dos proventos locais continuam quando o filtro deixa

#### Scenario: Documentos sem cache

- **GIVEN** uma carteira que não é demo e nenhum documento CVM em cache
- **WHEN** o segmento Documentos é desenhado
- **THEN** o título é "Nenhum documento CVM em cache."
- **THEN** a segunda linha é "A CVM ainda não passou por aqui. O topo espera sentado."
- **THEN** o botão "Atualizar documentos" está visível

#### Scenario: Classe sem protocolo

- **GIVEN** a carteira com Cripto
- **WHEN** o usuário filtra a agenda em Cripto
- **THEN** o título diz que Cripto não protocola documento CVM nesta agenda
- **THEN** a segunda linha é "O topo não insiste. Essa classe fica de fora da CVM."
- **THEN** o botão "Ver outras classes" limpa o filtro de classe

#### Scenario: Manchete que não é do ticker

- **GIVEN** o segmento Notícias com um texto de busca que não encontra manchete
- **WHEN** a lista é desenhada
- **THEN** o título é "Nenhuma manchete com esse filtro."
- **THEN** a segunda linha diz que a busca não completa com notícia genérica
