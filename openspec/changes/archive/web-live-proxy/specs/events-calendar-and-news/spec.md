# Calendário de eventos e notícias da carteira

Delta sobre `openspec/specs/events-calendar-and-news/spec.md`.

A frase "Abrir o app SHALL NOT disparar essa busca" permanece: abrir a interface não busca. Um trabalho agendado, se o change `android-event-notifications` for aprovado, não é abertura da interface.

## MODIFIED Requirements

### Requirement: Atualização explícita, CORS e falha

Buscar CVM ou RSS SHALL ser um gesto explícito do botão de atualizar. Abrir a interface SHALL NOT disparar essa busca. Este change SHALL NOT agendar busca em segundo plano. Se o change `android-event-notifications` definir um trabalho agendado, esse trabalho não substitui o botão e a abertura da interface continua sem busca. No Android, com a URL do Worker vazia, o app SHALL conseguir pedir o ZIP do IPE e o RSS direto, com user-agent de navegador. Na Web, com a URL do Worker vazia, quando o navegador bloquear a origem, o app SHALL manter demo ou cache e SHALL explicar que a Web não alcança a CVM nem o RSS e que o Android alcança. Essa frase SHALL ser literal.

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

### Requirement: Notícias só da carteira ativa

O app SHALL buscar notícias apenas para posições ativas nas classes `acoes_br`, `fiis`, `bdrs` e `stocks_eua`. O app SHALL descartar a manchete se o título e o resumo não contêm o ticker nem o nome curto do emissor. O app SHALL NOT mostrar notícia de ticker que não seja posição ativa no momento da leitura, mesmo que o cache ainda a tenha. O app SHALL NOT consultar Renda Fixa, Previdência, Tesouro Direto nem Cripto, nem no caminho direto nem pelo Worker. Cripto permanece fora do feed: Bruno confirmou essa exclusão, e ela não depende de a URL do Worker estar preenchida. Categoria SHALL seguir a ordem resultado, provento, societário, mercado, pelas palavras definidas no desenho do change de calendário. Sentimento de item vindo de RSS SHALL ficar vazio. A primeira atualização SHALL cobrir no máximo oito tickers elegíveis, os de maior valor em reais, e SHALL oferecer um controle para buscar os demais, com no máximo três pedidos em paralelo. Cada pedido ao Worker SHALL levar um único ticker.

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
