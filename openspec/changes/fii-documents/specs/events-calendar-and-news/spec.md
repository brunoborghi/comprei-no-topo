# Calendário de eventos e notícias da carteira

Delta sobre `openspec/specs/events-calendar-and-news/spec.md`.

Cripto permanece fora do feed de notícias e fora de documento CVM. Este delta não mexe nessa exclusão.

## MODIFIED Requirements

### Requirement: Modelos de evento e de notícia

O app SHALL representar cada evento corporativo com ticker, classe, `eventType`, título, data de calendário, origem, URL de documento opcional, `isUpcoming` e `impactTag`. O app SHALL representar cada notícia com ticker, título, resumo, origem, instante de publicação, URL, categoria e sentimento opcional. Um campo opcional ausente no JSON SHALL NOT impedir o parse. `eventType` SHALL ser um de: `fato_relevante`, `comunicado`, `resultado`, `assembleia`, `subscricao`, `desdobramento`, `grupamento`, `data_com`, `pagamento`, `relatorio_gerencial`, `informe_mensal`, `outro`. JSON com `eventType` fora dessa lista SHALL ser lido como `outro`. Categoria de notícia SHALL ser uma de: `resultado`, `provento`, `societario`, `mercado`.

#### Scenario: JSON de evento sem URL

- **GIVEN** um JSON de evento com ticker, classe, tipo `informe_mensal`, título, data e origem, e sem `documentUrl`
- **WHEN** o app lê esse JSON
- **THEN** o evento existe, a URL fica vazia e o parse não falha

#### Scenario: Tipo desconhecido

- **GIVEN** um JSON de evento cujo `eventType` não está no conjunto fechado, e outro evento válido no mesmo lote
- **WHEN** o app lê esse JSON
- **THEN** o evento desconhecido entra como `outro` e o evento válido permanece

### Requirement: Data em America/Sao_Paulo

O app SHALL tratar `occursOn` como data de calendário em `America/Sao_Paulo`. O app SHALL calcular `isUpcoming` como verdadeiro quando `occursOn` é hoje ou um dia futuro nesse fuso. O app SHALL NOT deslocar uma data sem hora para o dia anterior por causa de UTC. `impactTag` SHALL ser derivado só do `eventType`: `alto` para `fato_relevante`, `resultado`, `assembleia`, `subscricao`, `desdobramento` e `grupamento`; `medio` para `comunicado`, `relatorio_gerencial` e `outro`; `info` para `data_com`, `pagamento` e `informe_mensal`. Valor de impacto gravado no JSON SHALL NOT vencer essa regra.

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

### Requirement: Agenda, documentos e filtros

A tela Eventos SHALL oferecer os segmentos Agenda, Documentos e Notícias. A Agenda SHALL abrir em dois grupos: Próximos (`isUpcoming`, data crescente) e Recentes (demais eventos com `occursOn` nos 14 dias anteriores, data decrescente). O usuário SHALL poder filtrar por texto de ticker, por classe, por `eventType` e pelo recorte próximos, recentes ou todos. Filtro sem resultado SHALL mostrar estado vazio. O segmento Documentos SHALL listar só eventos de origem `cvm-ipe`, `cvm-fii`, `cvm-fii-informe` ou documento de demonstração, do mais novo para o mais antigo.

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

Na atualização ao vivo de ações, o app SHALL ler o ZIP anual do IPE de companhias abertas em `dados.cvm.gov.br`, CSV separado por `;` e codificado em Latin-1, e SHALL ficar apenas com emissores cujo CNPJ está no mapa do ticker e com as categorias Fato Relevante, Comunicado ao Mercado, Dados Econômico-Financeiros, Assembleia, Aviso aos Acionistas, Calendário de Eventos Corporativos, Relatório Proventos e Documentos de Oferta de Distribuição Pública. O app SHALL gravar `documentUrl` com o `Link_Download` do CSV. Assembleia cuja categoria, tipo, espécie ou assunto contém "edital" ou "convocação" SHALL usar `Data_Referencia` como `occursOn`. Os demais documentos, inclusive ata de assembleia, SHALL usar `Data_Entrega`. Documento de FII SHALL seguir o requisito "Documentos CVM de FII", e não este. O app SHALL NOT tratar informe mensal de FII como `fato_relevante`. Ticker de ação BR ausente no mapa de emissores SHALL ser omitido dos documentos, com menção no status, sem falhar o lote inteiro.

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

## ADDED Requirements

### Requirement: Documentos CVM de FII

Para cada posição ativa em `fiis` cujo CNPJ está no mapa público de emissores, a atualização SHALL incluir evento `fato_relevante` e `relatorio_gerencial` a partir das linhas do CSV de documentos eventuais de fundos em que `TP_FUNDO_CLASSE` é `FII` e `TP_DOC` é `FATO RELEV` ou `RELAT GERENCIAL`, e evento `informe_mensal` a partir do ZIP de informe mensal de FII. `occursOn` de fato relevante e de relatório SHALL ser `DT_RECEB`, ou `DT_COMPTC` se o recebimento vier vazio. `occursOn` do informe SHALL ser a data de competência. O título do informe e do relatório SHALL citar a competência. O app SHALL guardar só a maior versão do informe para o mesmo ticker e a mesma competência. Fato relevante e relatório SHALL gravar `documentUrl` com `LINK_ARQ`. Informe SHALL ter URL vazia. Origem SHALL ser `cvm-fii` ou `cvm-fii-informe`. `AGO` SHALL virar `assembleia` com `occursOn` em `DT_RECEB` (ou `DT_COMPTC` se o recebimento vier vazio). `EDITAL AGO` SHALL virar `assembleia` com `occursOn` em `DT_COMPTC`. O impacto de `assembleia` permanece `alto`. O app SHALL NOT criar evento para os demais `TP_DOC`, inclusive regulamento, aviso ao mercado, `AGE` e demonstração anual. Ticker de FII sem CNPJ resolvido SHALL ser omitido, com menção no status, sem falhar o lote.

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

No segmento Documentos, cada `informe_mensal` SHALL ser um card, não só uma linha. O card SHALL mostrar a competência, o patrimônio líquido em reais, o resultado e a vacância. Os números SHALL usar figuras tabulares. O card SHALL NOT abrir navegador. A notificação desse informe, quando o resumo de documentos estiver ligado, SHALL NOT incluir patrimônio, resultado, vacância nem qualquer valor em reais.

Até a pergunta em aberto do desenho mudar a spec, os campos SHALL ser estes, medidos em 13/12/2026:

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

Bruno decidiu que o app baixa o cadastro da CVM, em vez de depender só de um mapa gerado fora do aparelho. O arquivo nomeado, `cad_fi.csv`, em 13/12/2026 não tem coluna de ticker e tem 7 FIIs em funcionamento. A spec segue o caminho recomendado da pergunta em aberto, até outra resposta:

O app SHALL baixar `registro_fundo_classe.zip` de `dados.cvm.gov.br` (o cadastro vivo) e SHALL usar `assets/issuer_map.json` como índice ticker → CNPJ, estendido aos FIIs listados pelo tool, sem quantidade e sem preço. O download SHALL atualizar a situação e o CNPJ dos tickers que o mapa já tem. O app SHALL NOT atribuir CNPJ por semelhança de nome quando houver mais de um fundo candidato. Ticker ausente no mapa SHALL ficar no status.

No Android, com rede móvel, o gesto padrão SHALL NOT baixar esse ZIP, e SHALL haver um controle explícito para baixar mesmo assim. Em Wi-Fi, o pedido SHALL ser condicional. 304 SHALL manter o mapa já salvo. O app SHALL NOT baixar o cadastro ao abrir a interface, e SHALL NOT repetir o download condicional mais de uma vez a cada 7 dias, salvo o botão de atualizar. Na Web, com URL e token do Worker, o app SHALL receber o ZIP por repasse (`GET /v1/registro-fundo`), sem CNPJ na query e sem parse no Worker. Na Web sem Worker, o app SHALL NOT baixar o cadastro e SHALL usar o mapa embarcado. O parse SHALL ocorrer fora da isolate de UI. O app SHALL guardar o mapa pequeno derivado, não precisa manter o ZIP para sempre depois do parse.

#### Scenario: Nome parecido não cola CNPJ

- **GIVEN** dois fundos no cadastro cuja denominação contém "renda urbana" e um ticker que o mapa não tem
- **WHEN** a atualização tenta resolver o CNPJ
- **THEN** nenhum dos dois CNPJs é gravado nesse ticker, e o status menciona a ausência

#### Scenario: Web sem Worker usa o mapa embarcado

- **GIVEN** a build Web, URL do Worker vazia, e um FII da demo presente no `issuer_map`
- **WHEN** o usuário atualiza
- **THEN** o app não pede `cad_fi.csv` nem o ZIP de registro, e o CNPJ do mapa embarcado pode filtrar o extrato se o extrato estiver em cache
